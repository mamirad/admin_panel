user = User.find_by(email: 'admin@accounts.com')
if user.blank?
	User.create(role: :admin, email: 'admin@accounts.com', password: 'password')
end