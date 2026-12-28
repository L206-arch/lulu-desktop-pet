# 水豚噜噜桌宠（Windows 免安装版）
# 只用 Windows 自带的 PowerShell 和 .NET，不需要 Node.js，不需要联网下载任何东西。

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$script:pats = 0
$script:dragging = $false
$script:moved = $false
$script:dragStartMouse = $null
$script:dragStartForm = $null
$script:bubbleUntil = [DateTime]::MinValue
$script:jumping = $false
$script:jumpStart = [DateTime]::MinValue
$script:baseTop = 0
$script:nextIdle = (Get-Date).AddSeconds((Get-Random -Minimum 45 -Maximum 91))
$script:lines = @(
    '噜噜在陪你写代码', '摸摸头，今天也要加油', '学累了就歇一会儿',
    '这道题你肯定能解出来', '喝口水吧', '噜噜眯起了眼睛，很享受',
    '今天也慢慢来', '强网杯，冲！'
)

$form = New-Object System.Windows.Forms.Form
$form.Text = '噜噜桌宠'
$form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
$form.StartPosition = [System.Windows.Forms.FormStartPosition]::Manual
$form.Size = New-Object System.Drawing.Size(260, 360)
$form.BackColor = [System.Drawing.Color]::Magenta
$form.TransparencyKey = [System.Drawing.Color]::Magenta
$form.TopMost = $true
$form.ShowInTaskbar = $false

$workArea = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
$form.Location = New-Object System.Drawing.Point(
    ($workArea.X + $workArea.Width - $form.Width - 30),
    ($workArea.Y + $workArea.Height - $form.Height - 10))

$bubble = New-Object System.Windows.Forms.Label
$bubble.AutoSize = $true
$bubble.MaximumSize = New-Object System.Drawing.Size(240, 0)
$bubble.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
$bubble.Font = New-Object System.Drawing.Font('Microsoft YaHei', 10)
$bubble.BackColor = [System.Drawing.Color]::FromArgb(255, 248, 236)
$bubble.ForeColor = [System.Drawing.Color]::FromArgb(107, 74, 31)
$bubble.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$bubble.Padding = New-Object System.Windows.Forms.Padding(8, 5, 8, 5)
$bubble.Location = New-Object System.Drawing.Point(10, 6)
$bubble.Visible = $false
$form.Controls.Add($bubble)

$pic = New-Object System.Windows.Forms.PictureBox
$imgPath = Join-Path $PSScriptRoot 'assets\lulu.png'
if (-not (Test-Path $imgPath)) {
    $b64 = Get-Content (Join-Path $PSScriptRoot 'assets\lulu.png.b64.txt') -Raw
    [IO.File]::WriteAllBytes($imgPath, [Convert]::FromBase64String($b64))
}
$pic.Image = [System.Drawing.Image]::FromFile($imgPath)
$pic.SizeMode = [System.Windows.Forms.PictureBoxSizeMode]::Zoom
$pic.Size = New-Object System.Drawing.Size(210, 277)
$pic.Location = New-Object System.Drawing.Point(25, 83)
$pic.BackColor = [System.Drawing.Color]::Transparent
$pic.Cursor = [System.Windows.Forms.Cursors]::Hand
$form.Controls.Add($pic)
$bubble.BringToFront()

function Say([string]$text) {
    $bubble.Text = $text
    $bubble.Left = [int](($form.ClientSize.Width - $bubble.Width) / 2)
    $bubble.Top = 6
    $bubble.Visible = $true
    $bubble.BringToFront()
    $script:bubbleUntil = (Get-Date).AddSeconds(2.6)
}

function Pat {
    $script:pats++
    if ($script:pats % 10 -eq 0) {
        Say "已经摸了 $($script:pats) 次啦"
    } else {
        Say $script:lines[(Get-Random -Minimum 0 -Maximum $script:lines.Count)]
    }
}

function Jump {
    if (-not $script:jumping) {
        $script:jumping = $true
        $script:jumpStart = Get-Date
        $script:baseTop = $form.Top
    }
    Say '噜噜跳起来啦'
}


function Organize-Desktop {
    $desktop = [Environment]::GetFolderPath('Desktop')
    $answer = [System.Windows.Forms.MessageBox]::Show(
        "噜噜会把桌面上的文件按类型移进「噜噜整理」文件夹（图片/文档/压缩包/程序/其他），快捷方式和文件夹不动，不会删除任何文件。继续吗？",
        '整理桌面', [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Question)
    if ($answer -ne [System.Windows.Forms.DialogResult]::Yes) { Say '好，那先不整理'; return }
    $groups = @{
        '图片' = @('.png','.jpg','.jpeg','.gif','.bmp','.webp','.svg')
        '文档' = @('.doc','.docx','.xls','.xlsx','.ppt','.pptx','.pdf','.txt','.md')
        '压缩包' = @('.zip','.rar','.7z','.tar','.gz')
        '程序' = @('.exe','.msi','.bat','.ps1','.py')
    }
    $root = Join-Path $desktop '噜噜整理'
    $moved = 0
    $log = @()
    Get-ChildItem -Path $desktop -File | Where-Object { $_.Extension -ne '.lnk' -and $_.Extension -ne '.url' } | ForEach-Object {
        $ext = $_.Extension.ToLower()
        $cat = '其他'
        foreach ($k in $groups.Keys) { if ($groups[$k] -contains $ext) { $cat = $k; break } }
        $dir = Join-Path $root $cat
        if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        $dest = Join-Path $dir $_.Name
        if (Test-Path $dest) {
            $dest = Join-Path $dir ($_.BaseName + '_' + (Get-Date -Format 'HHmmss') + $_.Extension)
        }
        Move-Item -Path $_.FullName -Destination $dest
        $log += "$($_.Name) -> $cat"
        $moved++
    }
    if ($moved -gt 0) {
        $log | Out-File -FilePath (Join-Path $root '整理记录.txt') -Encoding UTF8 -Append
        Say "整理好啦，移动了 $moved 个文件"
    } else {
        Say '桌面已经很整齐啦'
    }
}

$script:taskFile = Join-Path $PSScriptRoot 'tasks.txt'
function Ensure-TaskFile {
    if (-not (Test-Path $script:taskFile)) {
        @(
            '# 学习任务清单，一行一个任务，做完在前面加 [x]'
            '# 噜噜会按顺序提醒你第一个没做完的'
            '复习昨天的笔记'
            '刷 3 道 CTF 题'
            '写 40 分钟代码'
        ) | Out-File -FilePath $script:taskFile -Encoding UTF8
    }
}
function Show-NextTask {
    Ensure-TaskFile
    $next = Get-Content $script:taskFile -Encoding UTF8 |
        Where-Object { $_.Trim() -ne '' -and -not $_.TrimStart().StartsWith('#') -and -not $_.TrimStart().StartsWith('[x]') } |
        Select-Object -First 1
    if ($next) { Say "下一个任务：$next" } else { Say '任务全做完啦，噜噜为你骄傲' }
}

$menu = New-Object System.Windows.Forms.ContextMenuStrip
$chatItem = $menu.Items.Add('和噜噜聊天')
$chatItem.Add_Click({ Start-Process 'https://muse.ai'; Say '打开啦，来找我聊天吧' })
$organizeItem = $menu.Items.Add('整理桌面文件')
$organizeItem.Add_Click({ Organize-Desktop })
$taskItem = $menu.Items.Add('看下一个学习任务')
$taskItem.Add_Click({ Show-NextTask })
$editTaskItem = $menu.Items.Add('编辑任务清单')
$editTaskItem.Add_Click({ Ensure-TaskFile; Start-Process notepad.exe $script:taskFile })
[void]$menu.Items.Add('-')
$patItem = $menu.Items.Add('摸摸噜噜')
$patItem.Add_Click({ Pat })
$jumpItem = $menu.Items.Add('让噜噜跳一下')
$jumpItem.Add_Click({ Jump })
[void]$menu.Items.Add('-')
$exitItem = $menu.Items.Add('退出桌宠')
$exitItem.Add_Click({ $form.Close() })
$pic.ContextMenuStrip = $menu
$form.ContextMenuStrip = $menu

$pic.Add_MouseDown({
    param($sender, $e)
    if ($e.Button -eq [System.Windows.Forms.MouseButtons]::Left) {
        $script:dragging = $true
        $script:moved = $false
        $script:dragStartMouse = [System.Windows.Forms.Cursor]::Position
        $script:dragStartForm = $form.Location
    }
})

$pic.Add_MouseMove({
    param($sender, $e)
    if ($script:dragging) {
        $pos = [System.Windows.Forms.Cursor]::Position
        $dx = $pos.X - $script:dragStartMouse.X
        $dy = $pos.Y - $script:dragStartMouse.Y
        if ([Math]::Abs($dx) -gt 4 -or [Math]::Abs($dy) -gt 4) {
            $script:moved = $true
            $script:jumping = $false
            $form.Location = New-Object System.Drawing.Point(
                ($script:dragStartForm.X + $dx), ($script:dragStartForm.Y + $dy))
        }
    }
})

$pic.Add_MouseUp({
    param($sender, $e)
    if ($e.Button -eq [System.Windows.Forms.MouseButtons]::Left) {
        $script:dragging = $false
        if (-not $script:moved) { Pat }
    }
})

$pic.Add_DoubleClick({ Jump })

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 50
$timer.Add_Tick({
    $now = Get-Date

    if ($bubble.Visible -and $now -gt $script:bubbleUntil) {
        $bubble.Visible = $false
    }

    if ($script:jumping) {
        $elapsed = ($now - $script:jumpStart).TotalMilliseconds
        if ($elapsed -lt 550) {
            $offset = -46 * [Math]::Sin([Math]::PI * $elapsed / 550)
            $form.Top = $script:baseTop + [int]$offset
        } else {
            $form.Top = $script:baseTop
            $script:jumping = $false
        }
    }

    # 轻轻的呼吸感：高度在 275~279 之间慢慢变，脚底不动
    $phase = ($now.TimeOfDay.TotalMilliseconds % 3000) / 3000
    $height = 277 + [int][Math]::Round(2 * [Math]::Sin(2 * [Math]::PI * $phase))
    if ($pic.Height -ne $height) {
        $pic.Height = $height
        $pic.Top = $form.ClientSize.Height - $height
    }

    if ($now -ge $script:nextIdle) {
        if ((Get-Random -Minimum 0 -Maximum 100) -lt 70) {
            Say $script:lines[(Get-Random -Minimum 0 -Maximum $script:lines.Count)]
        }
        $script:nextIdle = $now.AddSeconds((Get-Random -Minimum 45 -Maximum 91))
    }
})
$timer.Start()

$form.Add_Shown({ Say '噜噜来啦，拖我到喜欢的位置' })

[System.Windows.Forms.Application]::Run($form)
