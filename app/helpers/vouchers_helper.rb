module VouchersHelper
  def friendly_voucher_type(voucher)
    return 'Bank Receive Voucher' if voucher.BRV?
    return 'Bank Payment Voucher' if voucher.BPV?
    return 'Cash Receive Voucher' if voucher.CRV?
    return 'Cash Payment Voucher' if voucher.CPV?
    voucher.voucher_type

  end
end
