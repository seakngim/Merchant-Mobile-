// Payouts — Khmer / Chinese UI strings. Keys are the exact English text.
// Payout account (MR4–MR6), payout schedule (MR7), report files (RP3–RP5).
const kmPayouts = <String, String>{
  // MR4 · Payout account
  'Payout account': 'គណនីទទួលប្រាក់',
  'Choose where your weekly payouts are sent. The account name must match your business registration.':
      'ជ្រើសរើសកន្លែងដែលការទូទាត់ប្រចាំសប្ដាហ៍របស់អ្នកត្រូវផ្ញើទៅ។ ឈ្មោះគណនីត្រូវតែដូចនឹងការចុះបញ្ជីអាជីវកម្មរបស់អ្នក។',
  'Your accounts': 'គណនីរបស់អ្នក',
  'Current': 'បច្ចុប្បន្ន',
  'Verifying': 'កំពុងផ្ទៀងផ្ទាត់',
  '••• {last4} · {name} · verified': '••• {last4} · {name} · បានផ្ទៀងផ្ទាត់',
  '••• {last4} · {name} · verifying': '••• {last4} · {name} · កំពុងផ្ទៀងផ្ទាត់',
  'We’re still verifying this account. You can use it once it’s verified.':
      'យើងកំពុងផ្ទៀងផ្ទាត់គណនីនេះនៅឡើយ។ អ្នកអាចប្រើវាបាន នៅពេលវាត្រូវបានផ្ទៀងផ្ទាត់រួច។',
  'Add bank account': 'បន្ថែមគណនីធនាគារ',
  'ABA, ACLEDA, Wing, Canadia, Prince and more': 'ABA, ACLEDA, Wing, Canadia, Prince និងច្រើនទៀត',
  'For your security we’ll send a code to {phone} before changing where payouts go.':
      'ដើម្បីសុវត្ថិភាពរបស់អ្នក យើងនឹងផ្ញើលេខកូដទៅ {phone} មុនពេលប្ដូរកន្លែងទទួលការទូទាត់។',
  'Use this account': 'ប្រើគណនីនេះ',
  'Payouts already go to this account': 'ការទូទាត់កំពុងផ្ញើទៅគណនីនេះរួចហើយ',
  'Future payouts will go to {account}': 'ការទូទាត់បន្ទាប់ៗនឹងផ្ញើទៅ {account}',

  // MR4o · Confirm payout change (OTP)
  'Security check': 'ការត្រួតពិនិត្យសុវត្ថិភាព',
  'Confirm payout change': 'បញ្ជាក់ការប្ដូរគណនីទទួលប្រាក់',
  'Enter the 6-digit code we sent to {p} to send future payouts to the account below.':
      'បញ្ចូលលេខកូដ 6 ខ្ទង់ដែលយើងបានផ្ញើទៅ {p} ដើម្បីផ្ញើការទូទាត់បន្ទាប់ៗទៅគណនីខាងក្រោម។',
  '{name} · from next payout ({date})': '{name} · ចាប់ពីការទូទាត់បន្ទាប់ ({date})',
  'Confirm change': 'បញ្ជាក់ការប្ដូរ',

  // MR5 · Add bank account
  'Bank': 'ធនាគារ',
  'Choose your bank': 'សូមជ្រើសរើសធនាគាររបស់អ្នក',
  'Bank name': 'ឈ្មោះធនាគារ',
  'e.g. Sathapana Bank': 'ឧ. ធនាគារ Sathapana',
  'Enter the bank name': 'សូមបញ្ចូលឈ្មោះធនាគារ',
  'Account holder name': 'ឈ្មោះម្ចាស់គណនី',
  'As shown on your bank account': 'ដូចដែលបង្ហាញលើគណនីធនាគាររបស់អ្នក',
  'Must match your business registration': 'ត្រូវតែដូចនឹងការចុះបញ្ជីអាជីវកម្មរបស់អ្នក',
  'Enter the account holder name': 'សូមបញ្ចូលឈ្មោះម្ចាស់គណនី',
  'Name is too short': 'ឈ្មោះខ្លីពេក',
  'Name can’t contain numbers': 'ឈ្មោះមិនអាចមានលេខទេ',
  'Account number': 'លេខគណនី',
  'e.g. 010 555 612': 'ឧ. 010 555 612',
  'Enter the account number': 'សូមបញ្ចូលលេខគណនី',
  'Account numbers are 6–16 digits': 'លេខគណនីមាន 6–16 ខ្ទង់',
  'Digits only — spaces are fine': 'តែលេខប៉ុណ្ណោះ — អាចដកឃ្លាបាន',
  '{bank} account · USD': 'គណនី {bank} · USD',
  'Use for payouts': 'ប្រើសម្រាប់ទទួលការទូទាត់',
  'Starting from the next payout after it’s verified': 'ចាប់ពីការទូទាត់បន្ទាប់ បន្ទាប់ពីវាត្រូវបានផ្ទៀងផ្ទាត់',
  'Add account': 'បន្ថែមគណនី',

  // MR6 · Bank account added
  'Bank account added': 'បានបន្ថែមគណនីធនាគារ',
  'We’re verifying it with {bank}. This usually takes under 1 hour — we’ll notify you when it’s ready.':
      'យើងកំពុងផ្ទៀងផ្ទាត់វាជាមួយ {bank}។ ជាធម្មតាចំណាយពេលតិចជាង 1 ម៉ោង — យើងនឹងជូនដំណឹងអ្នកនៅពេលរួចរាល់។',

  // MR7 · Payout schedule
  'Choose how often Red Ant sends your earnings to your bank account.': 'ជ្រើសរើសថា តើរ៉េតអានផ្ញើប្រាក់ចំណូលរបស់អ្នកទៅគណនីធនាគាររបស់អ្នកញឹកញាប់ប៉ុណ្ណា។',
  'Payout frequency': 'ភាពញឹកញាប់នៃការទូទាត់',
  'Daily': 'ប្រចាំថ្ងៃ',
  'Every business day': 'រៀងរាល់ថ្ងៃធ្វើការ',
  'Yesterday’s sales, Monday to Friday. Weekend sales are paid on Monday.': 'ការលក់ពីម្សិលមិញ ពីថ្ងៃច័ន្ទដល់ថ្ងៃសុក្រ។ ការលក់ចុងសប្ដាហ៍ត្រូវបានទូទាត់នៅថ្ងៃច័ន្ទ។',
  'Weekly': 'ប្រចាំសប្ដាហ៍',
  'Every Monday': 'រៀងរាល់ថ្ងៃច័ន្ទ',
  'Monday–Sunday sales of the previous week.': 'ការលក់ពីថ្ងៃច័ន្ទ–អាទិត្យ នៃសប្ដាហ៍មុន។',
  'Monthly': 'ប្រចាំខែ',
  'On the 1st of each month': 'នៅថ្ងៃទី 1 នៃខែនីមួយៗ',
  'All sales from the previous month in one payout.': 'ការលក់ទាំងអស់ពីខែមុន ក្នុងការទូទាត់តែមួយ។',
  'Changes start after your current payout period. Sales already in this period are paid on the old schedule.':
      'ការផ្លាស់ប្ដូរចាប់ផ្ដើមបន្ទាប់ពីរយៈពេលទូទាត់បច្ចុប្បន្នរបស់អ្នក។ ការលក់ដែលមានក្នុងរយៈពេលនេះរួចហើយ នឹងទូទាត់តាមកាលវិភាគចាស់។',
  'Save schedule': 'រក្សាទុកកាលវិភាគ',
  'Your payout schedule is unchanged': 'កាលវិភាគទូទាត់របស់អ្នកមិនបានផ្លាស់ប្ដូរទេ',
  'Payout schedule saved · {schedule}': 'បានរក្សាទុកកាលវិភាគទូទាត់ · {schedule}',
  'Daily · every business day': 'ប្រចាំថ្ងៃ · រៀងរាល់ថ្ងៃធ្វើការ',
  'Monthly · on the 1st': 'ប្រចាំខែ · នៅថ្ងៃទី 1',

  // RP3 · Report ready
  'Report ready': 'របាយការណ៍រួចរាល់',
  '{size} · {n} rows · opens in Excel': '{size} · {n} ជួរ · បើកក្នុង Excel',
  '{size} · {n} pages · charts included': '{size} · {n} ទំព័រ · មានក្រាហ្វ',
  'Open file': 'បើកឯកសារ',
  'Showing {n} of {total} rows': 'បង្ហាញ {n} ក្នុងចំណោម {total} ជួរ',

  // Report document (RP3 preview / RP5 viewer)
  'Sales report': 'របាយការណ៍លក់',
  'Avg': 'មធ្យម',
  'Top products & payouts': 'ផលិតផលលក់ដាច់ និងការទូទាត់',
  'Commission (15%)': 'កម្រៃជើងសារ (15%)',
  'Sales by day of week': 'ការលក់តាមថ្ងៃនៃសប្ដាហ៍',
  'Best day': 'ថ្ងៃល្អបំផុត',
  'Delivery / pickup': 'ដឹកជញ្ជូន / មកយក',
  'Cancelled orders': 'ការកុម្ម៉ង់ដែលបានបោះបង់',
  'Page {n} of {total}': 'ទំព័រ {n} នៃ {total}',
  'Total': 'សរុប',
  '+ {n} more orders': '+ ការកុម្ម៉ង់ {n} ទៀត',

  // RP5 · Report file viewer
  '{n} rows': '{n} ជួរ',
  'Saved in Files › Red Ant': 'បានរក្សាទុកក្នុង Files › រ៉េតអាន',
  'Open with…': 'បើកជាមួយ…',

  // RP4 · Share report sheet
  'Send to': 'ផ្ញើទៅ',
  'Share via': 'ចែករំលែកតាម',
  'Bakery team': 'ក្រុមហាងនំ',
  'Accountant': 'គណនេយ្យករ',
  'Group · {n}': 'ក្រុម · {n}',
  'Sent to {name} ({role}) on {app}': 'បានផ្ញើទៅ {name} ({role}) តាម {app}',
  'Shared via {app} · {file}': 'បានចែករំលែកតាម {app} · {file}',
  'More contacts are coming in the next build': 'ទំនាក់ទំនងបន្ថែមនឹងមកដល់ក្នុងកំណែបន្ទាប់',
  'Copy secure link': 'ចម្លងតំណសុវត្ថិភាព',
  'Anyone with the link can view · expires in 7 days': 'អ្នកណាដែលមានតំណអាចមើលបាន · ផុតកំណត់ក្នុង 7 ថ្ងៃ',
  'Secure link copied · expires in 7 days': 'បានចម្លងតំណសុវត្ថិភាព · ផុតកំណត់ក្នុង 7 ថ្ងៃ',
};

const zhPayouts = <String, String>{
  // MR4 · Payout account
  'Payout account': '收款账户',
  'Choose where your weekly payouts are sent. The account name must match your business registration.': '选择每周结算款项的收款账户。账户名称必须与您的营业登记一致。',
  'Your accounts': '您的账户',
  'Current': '当前',
  'Verifying': '验证中',
  '••• {last4} · {name} · verified': '••• {last4} · {name} · 已验证',
  '••• {last4} · {name} · verifying': '••• {last4} · {name} · 验证中',
  'We’re still verifying this account. You can use it once it’s verified.': '我们仍在验证此账户，验证通过后即可使用。',
  'Add bank account': '添加银行账户',
  'ABA, ACLEDA, Wing, Canadia, Prince and more': 'ABA、ACLEDA、Wing、Canadia、Prince 等',
  'For your security we’ll send a code to {phone} before changing where payouts go.': '为了您的安全，更改收款账户前我们会向 {phone} 发送验证码。',
  'Use this account': '使用此账户',
  'Payouts already go to this account': '结算款项已转入此账户',
  'Future payouts will go to {account}': '今后的结算将转入 {account}',

  // MR4o · Confirm payout change (OTP)
  'Security check': '安全验证',
  'Confirm payout change': '确认更改收款账户',
  'Enter the 6-digit code we sent to {p} to send future payouts to the account below.': '请输入我们发送至 {p} 的 6 位验证码，以便今后的结算转入以下账户。',
  '{name} · from next payout ({date})': '{name} · 自下次结算起（{date}）',
  'Confirm change': '确认更改',

  // MR5 · Add bank account
  'Bank': '银行',
  'Choose your bank': '请选择您的银行',
  'Bank name': '银行名称',
  'e.g. Sathapana Bank': '例如 Sathapana Bank',
  'Enter the bank name': '请输入银行名称',
  'Account holder name': '账户持有人姓名',
  'As shown on your bank account': '与银行账户上显示的一致',
  'Must match your business registration': '必须与您的营业登记一致',
  'Enter the account holder name': '请输入账户持有人姓名',
  'Name is too short': '名称太短',
  'Name can’t contain numbers': '名称不能包含数字',
  'Account number': '账号',
  'e.g. 010 555 612': '例如 010 555 612',
  'Enter the account number': '请输入账号',
  'Account numbers are 6–16 digits': '账号为 6–16 位数字',
  'Digits only — spaces are fine': '仅限数字，可包含空格',
  '{bank} account · USD': '{bank} 账户 · 美元',
  'Use for payouts': '用于收款',
  'Starting from the next payout after it’s verified': '验证通过后，从下次结算开始',
  'Add account': '添加账户',

  // MR6 · Bank account added
  'Bank account added': '银行账户已添加',
  'We’re verifying it with {bank}. This usually takes under 1 hour — we’ll notify you when it’s ready.': '我们正在与 {bank} 验证该账户，通常不超过 1 小时，完成后会通知您。',

  // MR7 · Payout schedule
  'Choose how often Red Ant sends your earnings to your bank account.': '选择 Red Ant 向您的银行账户转入收入的频率。',
  'Payout frequency': '结算频率',
  'Daily': '每日',
  'Every business day': '每个工作日',
  'Yesterday’s sales, Monday to Friday. Weekend sales are paid on Monday.': '周一至周五结算前一天的销售额，周末销售额于周一结算。',
  'Weekly': '每周',
  'Every Monday': '每周一',
  'Monday–Sunday sales of the previous week.': '结算上周周一至周日的销售额。',
  'Monthly': '每月',
  'On the 1st of each month': '每月 1 日',
  'All sales from the previous month in one payout.': '上个月的全部销售额一次性结算。',
  'Changes start after your current payout period. Sales already in this period are paid on the old schedule.': '更改将在当前结算周期结束后生效。本周期内已产生的销售额仍按原周期结算。',
  'Save schedule': '保存结算周期',
  'Your payout schedule is unchanged': '您的结算周期未更改',
  'Payout schedule saved · {schedule}': '结算周期已保存 · {schedule}',
  'Daily · every business day': '每日 · 每个工作日',
  'Monthly · on the 1st': '每月 · 1 日',

  // RP3 · Report ready
  'Report ready': '报表已生成',
  '{size} · {n} rows · opens in Excel': '{size} · {n} 行 · 可用 Excel 打开',
  '{size} · {n} pages · charts included': '{size} · {n} 页 · 含图表',
  'Open file': '打开文件',
  'Showing {n} of {total} rows': '显示 {n} / {total} 行',

  // Report document (RP3 preview / RP5 viewer)
  'Sales report': '销售报表',
  'Avg': '平均',
  'Top products & payouts': '热销商品与结算',
  'Commission (15%)': '佣金（15%）',
  'Sales by day of week': '按星期的销售额',
  'Best day': '最佳日',
  'Delivery / pickup': '外送 / 自取',
  'Cancelled orders': '已取消订单',
  'Page {n} of {total}': '第 {n} 页，共 {total} 页',
  'Total': '合计',
  '+ {n} more orders': '另有 {n} 笔订单',

  // RP5 · Report file viewer
  '{n} rows': '{n} 行',
  'Saved in Files › Red Ant': '已保存至 文件 › Red Ant',
  'Open with…': '打开方式…',

  // RP4 · Share report sheet
  'Send to': '发送给',
  'Share via': '分享方式',
  'Bakery team': '烘焙团队',
  'Accountant': '会计',
  'Group · {n}': '群组 · {n}',
  'Sent to {name} ({role}) on {app}': '已通过 {app} 发送给 {name}（{role}）',
  'Shared via {app} · {file}': '已通过 {app} 分享 · {file}',
  'More contacts are coming in the next build': '更多联系人将在下个版本推出',
  'Copy secure link': '复制安全链接',
  'Anyone with the link can view · expires in 7 days': '任何拥有链接的人均可查看 · 7 天后失效',
  'Secure link copied · expires in 7 days': '安全链接已复制 · 7 天后失效',
};
