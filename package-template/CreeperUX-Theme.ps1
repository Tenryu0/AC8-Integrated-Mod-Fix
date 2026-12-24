function Convert-CxColor([string]$Value){
 if($Value -match '^rgba\((\d+),\s*(\d+),\s*(\d+),\s*([.\d]+)\)$'){
  $alpha=[byte][Math]::Round(255*[double]::Parse($Matches[4],[Globalization.CultureInfo]::InvariantCulture))
  return [Windows.Media.Color]::FromArgb($alpha,[byte]$Matches[1],[byte]$Matches[2],[byte]$Matches[3])
 }
 return [Windows.Media.ColorConverter]::ConvertFromString($Value)
}
function Set-CreeperUXTheme($Window,[ValidateSet('dark','light')][string]$Mode){
 $tokens=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'ui/creeperux/tokens.json') -Raw -Encoding UTF8 | ConvertFrom-Json
 foreach($property in $tokens.color.PSObject.Properties){
  if($property.Name -eq 'shadow'){continue}
  $key='Cx'+(($property.Name -split '-' | ForEach-Object {(Get-Culture).TextInfo.ToTitleCase($_)}) -join '')
  $color=Convert-CxColor $property.Value.$Mode
  $Window.Resources[$key]=[Windows.Media.SolidColorBrush]::new($color)
 }
 if([Windows.SystemParameters]::HighContrast){
  foreach($name in 'Bg','Deep','Panel','Raised','Hover','AccentSoft'){$Window.Resources['Cx'+$name]=[Windows.SystemColors]::WindowBrush}
  foreach($name in 'Text','Muted','Line','Boundary','Bad','Warn','Info','Good'){$Window.Resources['Cx'+$name]=[Windows.SystemColors]::WindowTextBrush}
  foreach($name in 'Accent','AccentHi','AccentMark','AccentText','Focus'){$Window.Resources['Cx'+$name]=[Windows.SystemColors]::HighlightBrush}
  $Window.Resources['CxOnAccent']=[Windows.SystemColors]::HighlightTextBrush
 }
 $fontRoot=[Uri]::new(((Join-Path $PSScriptRoot 'ui/creeperux/fonts').TrimEnd('\')+'\'))
 $Window.Resources['CxSans']=[Windows.Media.FontFamily]::new('Segoe UI, Microsoft YaHei UI')
 $Window.Resources['CxDisplay']=[Windows.Media.FontFamily]::new($fontRoot,'./#Chakra Petch SemiBold')
 $Window.Resources['CxMono']=[Windows.Media.FontFamily]::new($fontRoot,'./#Share Tech Mono')
}
function Set-AC8WindowIcon($Window){
 # Title bar and taskbar icon (app\AC8.ico of this package); a missing icon keeps the default.
 $path=[IO.Path]::Combine($PSScriptRoot,'app','AC8.ico')
 if([IO.File]::Exists($path)){try{$Window.Icon=[Windows.Media.Imaging.BitmapFrame]::Create([Uri]::new($path))}catch{}}
}
function Show-CreeperUXConfirmation($Owner,[string]$Message,[switch]$PassThru,[string]$Title='备份并清理',[string]$ConfirmText='确认归属并清理',[string]$WindowTitle='确认清理'){
 # Defaults: the cleanup confirmation. Updates, repair and mod management pass their own title and action.
 $dialog=[Windows.Window]::new()
 $dialog.Title=$WindowTitle;$dialog.Width=510;$dialog.SizeToContent='Height';$dialog.ResizeMode='NoResize'
 if(!$PassThru){$dialog.Owner=$Owner}
 $dialog.WindowStartupLocation='CenterOwner';$dialog.ShowInTaskbar=$false
 $dialog.Resources.MergedDictionaries.Add($Owner.Resources)
 $dialog.SetResourceReference([Windows.Controls.Control]::BackgroundProperty,'CxPanel')
 $dialog.SetResourceReference([Windows.Controls.Control]::ForegroundProperty,'CxText')
 $dialog.SetResourceReference([Windows.Controls.Control]::FontFamilyProperty,'CxSans')
 $dialog.FontSize=13
 $panel=[Windows.Controls.StackPanel]::new();$panel.Margin=[Windows.Thickness]::new(24);$dialog.Content=$panel
 $heading=[Windows.Controls.TextBlock]::new();$heading.Text=$Title;$heading.FontSize=22;$heading.Margin=[Windows.Thickness]::new(0,0,0,16);[void]$panel.Children.Add($heading)
 $body=[Windows.Controls.TextBlock]::new();$body.Text=$Message;$body.TextWrapping='Wrap';$body.LineHeight=21;[void]$panel.Children.Add($body)
 $actions=[Windows.Controls.StackPanel]::new();$actions.Orientation='Horizontal';$actions.HorizontalAlignment='Right';$actions.Margin=[Windows.Thickness]::new(0,24,0,0);[void]$panel.Children.Add($actions)
 $cancel=[Windows.Controls.Button]::new();$cancel.Content='取消';$cancel.IsCancel=$true;$cancel.IsDefault=$true;$cancel.Margin=[Windows.Thickness]::new(0,0,8,0);[void]$actions.Children.Add($cancel)
 $confirm=[Windows.Controls.Button]::new();$confirm.Content=$ConfirmText;$confirm.Tag='primary';[void]$actions.Children.Add($confirm)
 $confirm.Add_Click({param($sender,$event) [Windows.Window]::GetWindow($sender).DialogResult=$true})
 if($PassThru){return $dialog}
 return $dialog.ShowDialog() -eq $true
}
function Show-CreeperUXHelpDialog($Owner,[switch]$PassThru){
 $dialog=[Windows.Window]::new()
 $dialog.Title='帮助与常见问题（FAQ）';$dialog.Width=580;$dialog.SizeToContent='Height';$dialog.ResizeMode='NoResize'
 if(!$PassThru){$dialog.Owner=$Owner}
 $dialog.WindowStartupLocation='CenterOwner';$dialog.ShowInTaskbar=$false
 $dialog.Resources.MergedDictionaries.Add($Owner.Resources)
 $dialog.SetResourceReference([Windows.Controls.Control]::BackgroundProperty,'CxPanel')
 $dialog.SetResourceReference([Windows.Controls.Control]::ForegroundProperty,'CxText')
 $dialog.SetResourceReference([Windows.Controls.Control]::FontFamilyProperty,'CxSans')
 $dialog.FontSize=13
 $root=[Windows.Controls.StackPanel]::new();$root.Margin=[Windows.Thickness]::new(24);$dialog.Content=$root
 $heading=[Windows.Controls.TextBlock]::new();$heading.Text='帮助与常见问题';$heading.FontSize=20;$heading.FontWeight='SemiBold';$heading.Margin=[Windows.Thickness]::new(0,0,0,12);[void]$root.Children.Add($heading)
 $scroll=[Windows.Controls.ScrollViewer]::new();$scroll.MaxHeight=420;$scroll.VerticalScrollBarVisibility='Auto';[void]$root.Children.Add($scroll)
 $items=[Windows.Controls.StackPanel]::new();$scroll.Content=$items
 $qa=@(
  @{Q='1. 内置 MOD 管理器去哪了？';A='从 v2.6.0.0 起移除了内置第三方 MOD 管理器，以便将飞控与第三方 MOD 分开维护。你仍可正常使用兼容的第三方 MOD。'},
  @{Q='2. 第三方 MOD 放哪里？';A='按各 MOD 作者说明手动安装到游戏目录：UE4SS Lua / DLL MOD 与 IoStoreLoaderMod 本体放在 Game\Binaries\Win64\ue4ss\Mods\；由 IoStoreLoaderMod 加载的 .utoc/.ucas 或 *_P.pak 资源包放在 Game\Binaries\Win64\ue4ss\Mods\IoStoreLoaderMod\<Mod目录>\（或 Game\Content\Paks\~mods\）。本工具绝不接管、改写 mods.txt 或删除第三方 MOD。'},
  @{Q='3. 更新飞控要不要重装第三方 MOD？';A='不需要。从 v2.6.0.0 更新到小版本时，将新版解压到新目录、按需复制 MouseAim-Settings.ini 与 Keybindings.ini、准备运行库后保存设置并替换 Steam 启动选项即可；共享 UE4SS 与已独立安装的第三方 MOD 均原位保留。（游戏本体更新后，个别第三方 MOD 仍可能需要各自适配。）'},
  @{Q='4. 卸载飞控会删掉什么？';A='清空 Steam 启动选项并删除飞控便携文件夹即可卸载飞控，不会删除游戏目录内的共享 UE4SS 或任何第三方 MOD；日常退出与“备份并清理”也仅处理飞控自身会话文件。仅当不再使用任何第三方 MOD 且手动执行 Recover-Cleanup.ps1 -UninstallSharedRuntime -Interactive 时，才会校验归属并备份后移除本工具安装的共享 UE4SS。'}
 )
 foreach($entry in $qa){
  $q=[Windows.Controls.TextBlock]::new();$q.Text=$entry.Q;$q.FontWeight='SemiBold';$q.Margin=[Windows.Thickness]::new(0,8,0,4);$q.TextWrapping='Wrap';[void]$items.Children.Add($q)
  $a=[Windows.Controls.TextBlock]::new();$a.Text=$entry.A;$a.TextWrapping='Wrap';$a.LineHeight=20;$a.SetResourceReference([Windows.Controls.TextBlock]::ForegroundProperty,'CxMuted');[void]$items.Children.Add($a)
 }
 $footer=[Windows.Controls.TextBlock]::new();$footer.Text='完整中英文教程见便携包内：开始使用.md、docs\INSTALL.md、docs\en\INSTALL.md。';$footer.FontSize=12;$footer.Margin=[Windows.Thickness]::new(0,14,0,0);$footer.TextWrapping='Wrap';$footer.SetResourceReference([Windows.Controls.TextBlock]::ForegroundProperty,'CxQuiet');[void]$items.Children.Add($footer)
 $actions=[Windows.Controls.StackPanel]::new();$actions.Orientation='Horizontal';$actions.HorizontalAlignment='Right';$actions.Margin=[Windows.Thickness]::new(0,18,0,0);[void]$root.Children.Add($actions)
 $close=[Windows.Controls.Button]::new();$close.Content='关闭';$close.IsCancel=$true;$close.IsDefault=$true;$close.Tag='primary';[void]$actions.Children.Add($close)
 if($PassThru){return $dialog}
 return $dialog.ShowDialog()
}
