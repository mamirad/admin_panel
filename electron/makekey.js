// Run on YOUR computer only. Never ship this file to clients.
// Usage:  node makekey.js 2027-10-08
//         node makekey.js month     -> expires 1 month from today
//         node makekey.js year      -> expires 1 year from today
const crypto = require('crypto');

// Must be identical to SECRET in main.js
const SECRET = 'k9X2vQ7mLp4Zt8RwB3nYc6HdFa1JsUe5GoTi0Mx';

let arg = process.argv[2];
if (!arg) { console.log('Usage: node makekey.js <YYYY-MM-DD | month | year>'); process.exit(1); }

if (arg === 'month' || arg === 'year') {
  const d = new Date();
  if (arg === 'year') d.setFullYear(d.getFullYear() + 1);
  else d.setMonth(d.getMonth() + 1);
  const pad = n => String(n).padStart(2, '0');
  arg = `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
}

if (!/^\d{4}-\d{2}-\d{2}$/.test(arg)) { console.log('Date must look like 2027-10-08'); process.exit(1); }

const sig = crypto.createHmac('sha256', SECRET).update(arg).digest('hex').slice(0, 12);
console.log('Expires :', arg);
console.log('Key     :', arg + '.' + sig);
