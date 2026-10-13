[
	{ name: "Ali Supplier", partner_type: :supplier, phone: "0300-0000001" },
	{ name: "Green Fields Supplier", partner_type: :supplier, phone: "0300-0000002" },
	{ name: "City Wholesale Customer", partner_type: :customer, phone: "0300-0000003" },
	{ name: "Fresh Foods Customer", partner_type: :customer, phone: "0300-0000004" }
].each do |attrs|
	partner = BusinessPartner.find_or_initialize_by(name: attrs[:name])
	partner.assign_attributes(attrs.merge(status: :active))
	partner.save!
end
puts 'Business Partners initialized.'