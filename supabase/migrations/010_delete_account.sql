-- Dapur Beku — Migrasi 010: Hapus Akun Penjual
-- Memungkinkan pemilik akun menghapus akunnya sendiri beserta seluruh data
-- tokonya secara permanen. Hanya bisa dipanggil oleh user yang login.

CREATE OR REPLACE FUNCTION public.delete_seller_account()
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid UUID := auth.uid();
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Sesi login tidak ditemukan.';
  END IF;

  DELETE FROM public.seller_notifications WHERE seller_id = v_uid;
  DELETE FROM public.wa_sessions WHERE seller_id = v_uid;
  DELETE FROM public.restock_alerts WHERE seller_id = v_uid;
  DELETE FROM public.hitl_approvals WHERE seller_id = v_uid;
  DELETE FROM public.orders WHERE seller_id = v_uid;
  DELETE FROM public.messages WHERE seller_id = v_uid;
  DELETE FROM public.chats WHERE seller_id = v_uid;
  DELETE FROM public.products WHERE seller_id = v_uid;
  DELETE FROM public.seller_settings WHERE id = v_uid::text;
  DELETE FROM public.seller_profiles WHERE id = v_uid;
  DELETE FROM auth.users WHERE id = v_uid;
END;
$$;

REVOKE ALL ON FUNCTION public.delete_seller_account() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.delete_seller_account() TO authenticated;
