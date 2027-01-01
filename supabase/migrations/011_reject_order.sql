-- ============================================================================
-- Dapur Beku — Migrasi 011: Tolak Pesanan & Pengembalian Stok Otomatis
-- ============================================================================
-- Tujuan:
--   1. Menyediakan helper `_restore_order_stock` untuk mengembalikan stok
--      produk saat pesanan ditolak/dibatalkan:
--        - Jika pesanan belum dipotong stok ('Menunggu Bayar'), kurangi
--          `booked_stock` sesuai `qty` tiap item.
--        - Jika pesanan sudah dipotong stok ('Lunas' / 'Bayar di Tempat'),
--          tambahkan kembali `available_stock` sesuai `qty` tiap item.
--   2. Menyediakan RPC `reject_order` yang secara atomik:
--        - Memvalidasi kepemilikan (`seller_id = auth.uid()`).
--        - Mengembalikan stok produk.
--        - Mengubah `orders.payment_status` & `orders.fulfillment_status`
--          menjadi 'Dibatalkan'.
--        - Menandai `hitl_approvals` yang masih 'Pending' menjadi 'Rejected'.
--   3. Memperbarui RPC `reject_order_payment` (dipakai tombol Tolak di Beranda)
--      agar ikut membatalkan pesanan dan mengembalikan stok secara atomik.
-- ============================================================================

CREATE OR REPLACE FUNCTION public._restore_order_stock(
  p_items JSONB,
  p_seller_id UUID,
  p_was_deducted BOOLEAN DEFAULT FALSE
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_item JSONB;
  v_qty INTEGER;
BEGIN
  IF p_items IS NULL OR jsonb_typeof(p_items) <> 'array' THEN
    RETURN;
  END IF;

  FOR v_item IN SELECT * FROM jsonb_array_elements(p_items) LOOP
    v_qty := GREATEST(COALESCE((v_item->>'qty')::INTEGER, 0), 0);
    IF v_qty > 0 THEN
      IF p_was_deducted THEN
        UPDATE public.products
           SET available_stock = available_stock + v_qty,
               updated_at = NOW()
         WHERE id = v_item->>'product_id'
           AND (p_seller_id IS NULL OR seller_id IS NULL OR seller_id = p_seller_id);
      ELSE
        UPDATE public.products
           SET booked_stock = GREATEST(booked_stock - v_qty, 0),
               updated_at = NOW()
         WHERE id = v_item->>'product_id'
           AND (p_seller_id IS NULL OR seller_id IS NULL OR seller_id = p_seller_id);
      END IF;
    END IF;
  END LOOP;
END;
$$;

REVOKE ALL ON FUNCTION public._restore_order_stock(JSONB, UUID, BOOLEAN) FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.reject_order(
  p_order_id UUID,
  p_approval_id UUID DEFAULT NULL,
  p_reason TEXT DEFAULT ''
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid UUID;
  v_order public.orders%ROWTYPE;
  v_was_deducted BOOLEAN;
BEGIN
  v_uid := auth.uid();
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Sesi login tidak ditemukan';
  END IF;

  SELECT * INTO v_order
    FROM public.orders
   WHERE id = p_order_id
     AND seller_id = v_uid
   FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Pesanan tidak ditemukan';
  END IF;

  IF LOWER(COALESCE(v_order.payment_status, '')) IN ('dibatalkan', 'ditolak')
     OR LOWER(COALESCE(v_order.fulfillment_status, '')) IN ('dibatalkan', 'ditolak') THEN
    RAISE EXCEPTION 'Pesanan % sudah ditolak atau dibatalkan', v_order.order_code;
  END IF;

  IF LOWER(COALESCE(v_order.fulfillment_status, '')) = 'selesai' THEN
    RAISE EXCEPTION 'Pesanan % sudah selesai dan tidak dapat ditolak', v_order.order_code;
  END IF;

  v_was_deducted := v_order.payment_status IN ('Lunas', 'Bayar di Tempat');

  PERFORM public._restore_order_stock(
    v_order.items,
    v_order.seller_id,
    v_was_deducted
  );

  UPDATE public.orders
     SET payment_status = 'Dibatalkan',
         fulfillment_status = 'Dibatalkan'
   WHERE id = v_order.id;

  IF p_approval_id IS NOT NULL THEN
    UPDATE public.hitl_approvals
       SET approval_status = 'Rejected',
           reject_reason = COALESCE(NULLIF(TRIM(p_reason), ''), reject_reason, '')
     WHERE id = p_approval_id
       AND seller_id = v_uid
       AND approval_status = 'Pending';
  END IF;

  UPDATE public.hitl_approvals
     SET approval_status = 'Rejected',
         reject_reason = COALESCE(NULLIF(TRIM(p_reason), ''), reject_reason, '')
   WHERE order_id = v_order.id
     AND seller_id = v_uid
     AND approval_status = 'Pending';
END;
$$;

REVOKE ALL ON FUNCTION public.reject_order(UUID, UUID, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.reject_order(UUID, UUID, TEXT) TO authenticated;

CREATE OR REPLACE FUNCTION public.reject_order_payment(
  p_approval_id UUID,
  p_reason TEXT DEFAULT ''
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid UUID;
  v_order_id UUID;
BEGIN
  v_uid := auth.uid();
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Sesi login tidak ditemukan';
  END IF;

  SELECT order_id INTO v_order_id
    FROM public.hitl_approvals
   WHERE id = p_approval_id
     AND seller_id = v_uid
     AND approval_status = 'Pending';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Antrean konfirmasi tidak ditemukan atau sudah diproses';
  END IF;

  PERFORM public.reject_order(v_order_id, p_approval_id, p_reason);
END;
$$;

REVOKE ALL ON FUNCTION public.reject_order_payment(UUID, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.reject_order_payment(UUID, TEXT) TO authenticated;
