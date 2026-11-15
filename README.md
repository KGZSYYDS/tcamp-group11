# 深大日历：从 GitHub 复现

> 最新整理版本位于 main 分支（2026-11-15），包含当前有效源码、完整复现说明和终版 11.pptx。请优先使用 main；其他历史分支可能保留旧实现。

## 目标和已验证结果

无需学校账号登录即可查看月历和校园通知。现有分享网址：
https://szu-calendar-38260.app.workbuddy.host/?sharecode=AWDDGXHQE6

架构：浏览器 → WorkBuddy 云端轻量入口 → Tailscale Funnel → 运行本项目的 Windows 电脑（127.0.0.1:3000）→ WorkBuddy 公共数据服务。

2026-11-15 已从删除依赖后的源码重新执行 npm ci、生产构建和启动；本机首页、12 个页面资源均正常，公共通知接口返回 404 条数据；真实浏览器通过上述 WorkBuddy 网址看到日历和具体通知，没有做学校登录验证。

**归档状态不保持服务在线。** 本机不开机、服务停止或 Funnel 未开启时，原网址可能返回 502。安装包、node_modules、.next 均不随仓库提供。

## 账号、注册和公开配置

| 项目 | 查看日历是否需要 | 获取或注册方式 | 本仓库提供什么 |
|---|---|---|---|
| GitHub | 下载公开源码不需要登录；推送或私有仓库需要 | https://github.com/signup ，使用自己的账号，申请原仓库访问权限或 Fork | 仓库地址与源码 |
| Node.js/npm | 必需，无账号 | https://nodejs.org/ 下载 Windows 官方安装包 | package.json 和 package-lock.json |
| Tailscale | 运行公网源站必需 | https://tailscale.com/ ，用页面支持的身份提供商注册/登录自己的账号，创建或加入 tailnet | 安装、Funnel 和验证步骤，不含设备密钥 |
| WorkBuddy | 新建/管理云端入口需要；访问现有网页不需要管理账号 | https://www.workbuddy.cn/ ，按官方界面注册/登录自己的账号并安装桌面客户端 | 云端入口源码、现有 appId、部署参数 |
| 现有公共数据服务 | 日历数据需要 | 默认使用 lib/cloud.ts 中已配置的公开服务，无需学校账号 | 公开 endpoint、OAuth relay 和 publishableKey；不是云端管理凭据 |
| 学校统一认证/微信/WeFlow | 本次日历展示不需要 | 不在本次验收范围；若使用其他功能，使用自己的合法账号和本机工具 | 相关实现源码，不包含作者个人会话 |

没有核实到可交接的 WorkBuddy/Tailscale 管理密码，README 不编造密码。注册自己的账号可部署自己的入口；注册新账号不会自动获得原 appId、原设备或原域名的管理权限。要接管原应用，由原所有者通过服务支持的授权/协作方式提供权限。无须把 SSO 密码、短信验证码或设备私钥作为复现材料。

当前公开数据服务配置见本文末尾；其有效性依赖原云端资源继续保留。普通日历只读访问不需要数据库管理密码。公共通知快照保留在 data/board 和 data/web，但当前页面并不自动把快照当成数据库离线替代品。

## 一、获取源码并启动本机

本次验证使用 Node.js 24.20.0；云端转发入口要求 Node.js >=22。先安装 Node.js 和 Git，在 PowerShell 执行：

```powershell
git clone --branch main --single-branch https://github.com/KGZSYYDS/tcamp-group11.git
cd tcamp-group11
npm.cmd ci --no-audit --no-fund
npm.cmd run build:online
npm.cmd run serve
```

默认使用上面的 HTTPS 地址；私有仓库需要先获授权并完成 GitHub 身份验证。也可以在 GitHub 的 main 分支选择 Code → Download ZIP，无需配置 SSH 密钥。

保持 serve 终端运行。这里是临时启动，不会创建 Windows 登录启动项。PowerShell 使用 npm.cmd，避免本机执行策略拦截 npm.ps1。

打开 http://127.0.0.1:3000/ 应能看到日历。检查 http://127.0.0.1:3000/api/events 应返回含 events 数组的 JSON，不应含 error。通知数会随云端数据变化，不强求永远为 404。

**不要**给本机源站设置 SZU_UPSTREAM_ORIGIN；这个变量会让 Next.js 转发请求，配置不当会形成代理循环。

## 二、注册并启动 Tailscale 公网源站

1. 按 https://tailscale.com/docs/install/windows 安装官方 Windows 客户端，默认安装目录 C:\Program Files\Tailscale。
2. 打开托盘客户端，用自己的账号登录并加入自己的 tailnet；如接管原环境，需要原 tailnet 的合法访问权限。
3. 只临时使用时，在管理员 PowerShell 执行：

   ```powershell
   Set-Service Tailscale -StartupType Manual
   Start-Service Tailscale
   ```

   同时在 Windows 设置/任务管理器中关闭 Tailscale 登录启动，安装器可能默认重新启用它。
4. 在普通 PowerShell 中执行：

   ```powershell
   & "C:\Program Files\Tailscale\tailscale.exe" up --accept-routes=false --timeout=30s
   & "C:\Program Files\Tailscale\tailscale.exe" status
   ```

   若报告 NoState，先打开托盘客户端并完成登录，等状态恢复后重试。不要反复注销或删除设备。
5. 保持第一步的本机服务运行，在项目根目录执行：

   ```powershell
   npm.cmd run funnel
   ```

   如提示未开启 HTTPS 或 Funnel，用终端给出的官方控制台链接完成相应开通。官方说明：https://tailscale.com/docs/features/tailscale-funnel 。可直接允许当前设备使用 Funnel，不需要开放家庭路由器端口。
6. 记录命令最终输出的实际 https://设备名.tailnet名.ts.net 地址，使用手机蜂窝网络访问它，确认能显示日历，排除本机 MagicDNS 直连造成的误判。

原电脑原设备地址为 https://desktop-cbe32mg.tail3d2442.ts.net 。换电脑或换 tailnet 通常会得到不同地址；**不要把新设备地址误填为原地址**。

原电脑的状态文件仍保留在 Windows 系统数据目录；本仓库不包含它们。设备密钥不能用登录说明代替，不要将 C:\ProgramData\Tailscale 或个人 AppData 的 Tailscale 状态上传 GitHub。重装状态说明：https://tailscale.com/docs/features/client/uninstall 。

## 三、进入 WorkBuddy 网页

### A. 原所有者恢复原电脑

如果 Tailscale 恢复了原设备域名，且原 WorkBuddy 云端入口仍存在，完成前两节后直接访问原分享网址。不需要打开 WorkBuddy 或重新发布。

### B. 另一个人在自己的电脑部署

新电脑的 Funnel 地址不同，必须为云端入口配置新上游，不能直接假定原分享网址会自动转发过来。

在 WorkBuddy 打开本仓库，使用自己的账号创建网站应用。可把下面的部署要求直接交给 WorkBuddy；将 NEW_FUNNEL_ORIGIN 替换为第二节实际验证成功的地址：

> 将当前仓库的 output/workbuddy-entry 目录部署为 Node.js 网站应用。该目录只有 package.json 和 server.mjs，使用 Node.js >=22，端口 3000，启动命令 npm start，无第三方 npm 依赖。将环境变量 SZU_UPSTREAM 设置为 NEW_FUNNEL_ORIGIN，并把 SZU_PUBLIC_ORIGIN 设置为新应用最终的 HTTPS 公网域名。不要上传主项目根目录、data、认证数据或 node_modules。发布后把完整分享网址（包含平台生成的 sharecode，如果有）提供给我。先创建/取得应用域名，再设置 SZU_PUBLIC_ORIGIN；不要让它继续使用原应用域名。不要改成本机/云端相互转发的循环链路。

新应用会获得自己的网址。若拥有原应用管理权限，也可更新原应用上游配置以继续沿用原分享网址；会影响原应用所有访客，须由所有者安排切换，不能只改本机文件期待已部署代码随之变化。

官方发布说明：https://www.workbuddy.cn/docs/workbuddy/From-Beginner-to-Expert-Guide/Function-Description/App-Publishing/Web-App

现有应用配置（供获授权的维护者恢复，不是访问凭据）：

| 参数 | 值 |
|---|---|
| appId | wbapp_WwcJS4T83bl74j5agnBHwq |
| domainPrefix | szu-calendar |
| directory | output/workbuddy-entry |
| language | node |
| port | 3000 |
| startCmd | npm start |
| 原 SZU_UPSTREAM | https://desktop-cbe32mg.tail3d2442.ts.net |
| 原 SZU_PUBLIC_ORIGIN | https://szu-calendar-38260.app.workbuddy.host |
| 原分享网址 | https://szu-calendar-38260.app.workbuddy.host/?sharecode=AWDDGXHQE6 |

server.mjs 中保留原地址默认值；新部署必须覆盖这两个环境变量。机器本地的 .workbuddy 或 .wbapp 文件不随 GitHub 提供，另一人应由自己的 WorkBuddy 会话建立绑定，不能仅凭 appId取得管理权限。

### 验收顺序

1. 本机首页显示日历，/api/events 有公共通知且无 error。
2. 实际 Funnel 地址从外部网络可访问。
3. WorkBuddy 完整分享网址打开后，显示“深大日历”、月份、日期格子和具体通知。只检查日历，不要求学校登录。
4. 若 502：先查本机服务，再查 Tailscale/Funnel，最后查 WorkBuddy 入口上游配置。刚恢复连接时等待片刻再刷新。
5. 若空白：检查浏览器控制台及 /_next/static 的资源是否 200；重建后重启本机服务，不要让旧进程继续引用旧 chunk。

## 四、停止和清理

在本机管理员 PowerShell 中按顺序执行（将 serve 的终端 Ctrl+C 关闭）：

```powershell
& "C:\Program Files\Tailscale\tailscale.exe" funnel reset
# 在运行 npm.cmd run serve 的终端按 Ctrl+C
Stop-Service Tailscale
Set-Service Tailscale -StartupType Manual
```

确认进程退出后，在项目根目录可删除 node_modules、.next、tsconfig.tsbuildinfo 和 data/logs。下次通过 npm ci 和构建恢复。安装包和 Tailscale 程序可以重新下载，不需要打包进仓库；不要删除原设备状态后又假定域名一定不变。

## 资源和复现边界

源码、静态资源、依赖清单/锁文件、配置、公共通知快照、扩展源码和下载包、云端入口源码、最终 11.pptx 与版权许可保留。已移除旧随机隧道方案、旧说明/测试/调试产物及安装环境。

main 是本次整理后的最新文件快照，包含终版 11.pptx。其他历史分支或旧提交可能包含过时示例，不应据此填写账号。若使用学校登录、课表或作业同步功能，请在网页中输入复现者自己的学号和密码，按学校实际要求完成多因子验证；不得沿用历史示例中的身份信息。无需登录即可查看公共日历。仓库不提供可供复用的学校登录会话或密码。

本次实际验证了“原账号/原设备/现有云服务”恢复日历的路径；新账号注册、新 tailnet 和新 WorkBuddy 应用部署的路径基于当前代码接口与官方流程整理，尚未用第二个人的真实账号端到端验收。不能承诺未来平台套餐、域名、云资源和 npm 包永远可用。没有执行新账号注册，也没有导出整个云数据库。

若要求完全独立于原云库，需在自己的 WorkBuddy 账号开通云服务、按代码建立 events 等表与访问策略、导入公共通知并更换 lib/cloud.ts 配置；这不是简单复制公开连接配置能完成的，本次没有把未执行的数据库迁移写成已验证流程。云服务官方说明：https://www.workbuddy.cn/docs/workbuddy/From-Beginner-to-Expert-Guide/Function-Description/App-Publishing/Cloud-Services

## 现有公开数据服务配置

以下是客户端可用的公开连接参数，不是后台管理员密码；源码 lib/cloud.ts 使用相同配置：

```ts
export const publicConfig = {
  endpoint: "https://szu-calendar.app.workbuddy.host",
  oauthRelayBaseUrl: "https://www.workbuddy.cn/v2/as/genie-baas/oauth",
  publishableKey: "wbpk_WzXwYj6XGdnn7m7c2NTc2V_k6ZmPeTV5hMYlO7DXtHIUckhNgKMaVZy",
};
```


