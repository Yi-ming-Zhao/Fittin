# Android 定向试用验收（非正式发布）

| 检查 | 结果 |
|---|---|
| 构建 | [d434baa 的七项 CI](https://github.com/Yi-ming-Zhao/Fittin/actions/runs/46658899728) 全绿，包括签名 Android、Windows、Linux、macOS、无签名 iOS、Flutter/Web 数据迁移与后端 PostgreSQL 用例。 |
| 下载 | [覆盖安装 APK](https://fittin.hammerscholar.net/releases/testing/1.7.0-d434baa/fittin-android.apk)，93,747,802 字节；公开下载 SHA-256 为 `d91e0fec9d98d591d8d0af784e0a79970b85b9b2f6e9a4ae6ca86d0fb73c384a`。没有修改正式 latest.json。 |
| 包身份 | com.example.fittin_v2，1.7.0（34），原正式证书 SHA-256 为 `0c52c1350c14a360c833422967ac33469572e9acb64a33ddaad1a407532d0671`。 |
| 系统覆盖 | 独立 Android 16 模拟器安装线上 1.6.0（33），新建自由训练并记录阿诺德推举 2.5 kg × 12，再使用公开 APK 覆盖。首次安装时间不变，草稿回到第 2 组，第 1 组已完成，重量和未报用力程度保留。未使用真实账号。 |
| 离线恢复 | 在上述模拟器中断网记第 2 组、熄屏、停止应用、重新打开。仍在第 3 组，前两组已完成，休息按原截止时间到零；撤销并重记后仍为两组完成。不是实机通知/相机或真实用户联网验收。 |
| 后端 | 241 在本机从 d434baa 编译并启用向后兼容的有条件计划写入接口；保留原二进制 `.local/bin/fittin-backend.before-170-field-d434baa`。公开 readyz 就绪，匿名 POST /api/v1/sync/conditional/plans 返回 401。没有修改用户数据。 |
| 真机待办 | 请勿卸载。检查覆盖前后的账号和训练、飞行模式记组、锁屏通知、重开后撤销重记、联网两次后历史仍只有一份，再测相机授权和系统中断。iOS 无签名构建不能证明实机锁屏正常。 |

1.7.1（35）之后的改动与此安装包分开验收，不能借用此表声称在上一包中已交付。训练模板的云端版本保护不等同于旧客户端或所有训练实例字段都支持自动合并。
