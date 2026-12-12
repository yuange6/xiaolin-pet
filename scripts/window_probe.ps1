param([string]$OutputPath,[int]$ParentPid,[switch]$ChatHotkey)
# Local geometry, desktop-icon bounds/names and idle time only. No file edits, contents, keyboard hooks or network.
$ErrorActionPreference='Stop'
Add-Type @'
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Runtime.InteropServices;
public class FrostWindows {
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h,System.Text.StringBuilder name,int length);
 static bool Desktop(IntPtr h){
  var name=new System.Text.StringBuilder(128);GetClassName(h,name,128);
  return name.ToString()=="Progman"||name.ToString()=="WorkerW";
 }
 public delegate bool EnumProc(IntPtr h, IntPtr p);
 [StructLayout(LayoutKind.Sequential)] public struct Rect { public int L,T,R,B; }
 [StructLayout(LayoutKind.Sequential)] public struct MonitorInfo { public int cb; public Rect monitor,work; public uint flags; }
 [StructLayout(LayoutKind.Sequential)] public struct LastInput { public uint size,time; }
 [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc p,IntPtr l);
 [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
 [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h,out Rect r);
 [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h,out uint p);
 [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr h,int index);
 [DllImport("user32.dll")] static extern IntPtr MonitorFromWindow(IntPtr h,uint flags);
 [DllImport("user32.dll")] static extern bool GetMonitorInfo(IntPtr h,ref MonitorInfo m);
 [DllImport("user32.dll")] static extern bool GetLastInputInfo(ref LastInput l);
 [DllImport("user32.dll")] static extern bool SetProcessDpiAwarenessContext(IntPtr context);
 [DllImport("user32.dll")] static extern bool SetProcessDPIAware();
 [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h,uint a,out int value,int size);
 static string Box(Rect r,string id) {return "{\"id\":\""+id+"\",\"x\":"+r.L+",\"y\":"+r.T+",\"w\":"+(r.R-r.L)+",\"h\":"+(r.B-r.T)+"}";}
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern IntPtr FindWindow(string c,string n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern IntPtr FindWindowEx(IntPtr p,IntPtr a,string c,string n);
 public static IntPtr DesktopList() {
  IntPtr list=IntPtr.Zero;
  EnumWindows((h,p)=>{IntPtr v=FindWindowEx(h,IntPtr.Zero,"SHELLDLL_DefView",null);if(v!=IntPtr.Zero){list=FindWindowEx(v,IntPtr.Zero,"SysListView32",null);if(list!=IntPtr.Zero)return false;}return true;},IntPtr.Zero);
  return list;
 }
 public static void Init() {try{SetProcessDpiAwarenessContext(new IntPtr(-4));}catch{try{SetProcessDPIAware();}catch{}}}
 public static string Scan(uint own) {
  var result=new List<string>();var higher=new List<Rect>();
  EnumWindows((h,p)=>{
   uint pid;GetWindowThreadProcessId(h,out pid);Rect r;int cloaked=0;
   try{DwmGetWindowAttribute(h,14,out cloaked,4);}catch{}
   if(pid==own||!IsWindowVisible(h)||IsIconic(h)||cloaked!=0||(GetWindowLong(h,-20)&0x80)!=0||!GetWindowRect(h,out r)||r.R-r.L<240||r.B-r.T<120)return true;
   // Skip top edges covered by an earlier (higher-z) window.
   bool hidden=false;
   foreach(var upper in higher) {
    int overlap=Math.Max(0,Math.Min(r.R,upper.R)-Math.Max(r.L,upper.L));
    if(r.T>=upper.T&&r.T<upper.B&&overlap>(r.R-r.L)*0.75){hidden=true;break;}
   }
   if(!hidden)result.Add(Box(r,h.ToInt64().ToString()));higher.Add(r);return true;
  },IntPtr.Zero);
  Rect fg;IntPtr active=GetForegroundWindow();bool has=GetWindowRect(active,out fg);uint fgPid;GetWindowThreadProcessId(active,out fgPid);
  var monitor=new MonitorInfo();monitor.cb=Marshal.SizeOf(monitor);bool full=false;
  if(has&&fgPid!=own&&!Desktop(active)&&GetMonitorInfo(MonitorFromWindow(active,2),ref monitor))
   full=Math.Abs(fg.L-monitor.monitor.L)<=2&&Math.Abs(fg.T-monitor.monitor.T)<=2&&Math.Abs(fg.R-monitor.monitor.R)<=2&&Math.Abs(fg.B-monitor.monitor.B)<=2&&(GetWindowLong(active,-16)&0x00C00000)==0;
  var input=new LastInput();input.size=(uint)Marshal.SizeOf(input);GetLastInputInfo(ref input);
  double idle=unchecked((uint)Environment.TickCount-input.time)/1000.0;
  double utc=(DateTime.UtcNow.Ticks-621355968000000000L)/10000000.0;
  return "{\"utc\":"+utc.ToString("F3",CultureInfo.InvariantCulture)+",\"windows\":["+String.Join(",",result)+"],\"foreground\":"+(has&&fgPid!=own?Box(fg,"foreground"):"{}")+",\"fullscreen\":"+(full?"true":"false")+",\"idle\":"+idle.ToString("F2",CultureInfo.InvariantCulture)+"}";
 }
}
public static class FrostChatHotkey {
 [StructLayout(LayoutKind.Sequential)] struct Point { public int x,y; }
 [StructLayout(LayoutKind.Sequential)] struct Message { public IntPtr hwnd; public uint message; public UIntPtr wParam; public IntPtr lParam; public uint time; public Point point; public uint extra; }
 [DllImport("user32.dll")] static extern bool RegisterHotKey(IntPtr hwnd,int id,uint modifiers,uint key);
 [DllImport("user32.dll")] static extern bool UnregisterHotKey(IntPtr hwnd,int id);
 [DllImport("user32.dll")] static extern bool PeekMessage(out Message message,IntPtr hwnd,uint minimum,uint maximum,uint remove);
 static int serial=0;
 public static bool Enabled=false;
 public static void Start() { Enabled=RegisterHotKey(IntPtr.Zero,0x584C,0x4003,0x4C); }
 public static int Poll() { Message message;while(PeekMessage(out message,IntPtr.Zero,0x0312,0x0312,1)){if(message.wParam.ToUInt64()==0x584C)serial++;}return serial; }
 public static void Stop() { if(Enabled)UnregisterHotKey(IntPtr.Zero,0x584C);Enabled=false; }
}
'@
[FrostWindows]::Init()
if($ChatHotkey){[FrostChatHotkey]::Start()}
$icons=@();$lastIcons=[datetime]::MinValue
try{Add-Type -AssemblyName UIAutomationClient,UIAutomationTypes,WindowsBase}catch{}
function Read-DesktopIcons {
 $result=@()
 try {
  $handle=[FrostWindows]::DesktopList()
  if($handle -eq [IntPtr]::Zero){return ,$result}
  $root=[System.Windows.Automation.AutomationElement]::FromHandle($handle)
  $condition=[System.Windows.Automation.PropertyCondition]::new([System.Windows.Automation.AutomationElement]::ControlTypeProperty,[System.Windows.Automation.ControlType]::ListItem)
  $items=$root.FindAll([System.Windows.Automation.TreeScope]::Children,$condition)
  foreach($item in $items){
   if($result.Count -ge 120){break}
   $r=$item.Current.BoundingRectangle
   if($r.IsEmpty -or $r.Width -le 0 -or $r.Height -le 0){continue}
   $name=$item.Current.Name
   if($name.Length -gt 24){$name=$name.Substring(0,24)}
   $result+=@{id=('icon:'+ $item.Current.AutomationId+':'+[int]$r.X+':'+[int]$r.Y);x=[int]$r.X;y=[int]$r.Y;w=[int]$r.Width;h=[int]$r.Height;name=$name}
  }
 }catch{}
 return ,$result
}
while(Get-Process -Id $ParentPid -ErrorAction SilentlyContinue){
 try {
  if(((Get-Date)-$lastIcons).TotalSeconds -ge 3){$icons=Read-DesktopIcons;$lastIcons=Get-Date}
  $snapshot=[FrostWindows]::Scan($ParentPid)|ConvertFrom-Json
  $snapshot|Add-Member -NotePropertyName source_pid -NotePropertyValue $PID
  $snapshot|Add-Member -NotePropertyName icons -NotePropertyValue @($icons)
  $snapshot|Add-Member -NotePropertyName chat_hotkey -NotePropertyValue ([FrostChatHotkey]::Poll())
  $snapshot|Add-Member -NotePropertyName hotkey_available -NotePropertyValue ([FrostChatHotkey]::Enabled)
  [IO.File]::WriteAllText($OutputPath+'.tmp',($snapshot|ConvertTo-Json -Depth 6 -Compress))
  Move-Item -Force ($OutputPath+'.tmp') $OutputPath
 } catch {}
 Start-Sleep -Milliseconds $(if($snapshot.fullscreen){1000}else{400})
}
[FrostChatHotkey]::Stop()
