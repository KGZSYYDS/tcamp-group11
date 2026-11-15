' 深大日程助手 —— 登录 Windows 后自动在后台启动本地服务（端口 3000）
'
' 为什么必须有这个文件：
'   公网固定域名 https://desktop-cbe32mg.tail3d2442.ts.net 由 Tailscale Funnel
'   转发到本机 127.0.0.1:3000。3000 上没人监听时，打开域名就是 502。
'   Tailscale 自己是 Windows 服务、会自动启动，但 Next 服务不会，得靠这里拉起。
'
' 为什么用 VBS 而不是快捷方式：
'   VBS 的 Run 第二个参数传 0 表示隐藏窗口，不会在任务栏留一个黑框，
'   也不会因为用户误点关闭按钮把服务关掉。
'
' 为什么先 Sleep：
'   开机时网络栈和外置磁盘可能还没就绪，立刻启动容易失败。
'   等 20 秒再启动，代价是开机后约半分钟才能访问，比启动失败强。
'
' 为什么循环重试：
'   serve-local.mjs 自己会检查端口，已有健康实例就直接退出，所以多跑几次是安全的；
'   万一第一次因为端口还没释放而失败，第二轮能补上。

Set sh = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")

Dim root, nodeExe, script, attempt

root = "C:\Users\yukang\Desktop\tcamp-group11"
nodeExe = "C:\Program Files\nodejs\node.exe"
script = root & "\scripts\serve-local.mjs"

' 开机后等一会儿，让网络和服务就绪
WScript.Sleep 20000

For attempt = 1 To 3
  If fso.FileExists(nodeExe) And fso.FileExists(script) Then
    sh.CurrentDirectory = root
    sh.Run """" & nodeExe & """ """ & script & """", 0, False
  End If
  ' 给它 15 秒起来；失败的话下一轮再补
  WScript.Sleep 15000
Next
