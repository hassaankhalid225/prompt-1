// The values that are built into the phone apps, one --dart-define on each line. All of them are public.
//   node tool/defines.js <file with the settings>
const e = require('./server/env');

console.log(e.defines(e.load(process.argv[2]), e.forPhones).join('\n'));
