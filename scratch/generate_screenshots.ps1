Add-Type -AssemblyName System.Drawing

function Create-RoundedPath([float]$x, [float]$y, [float]$width, [float]$height, [float]$radius) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $diameter = $radius * 2
    if ($diameter -gt $width) { $diameter = $width }
    if ($diameter -gt $height) { $diameter = $height }
    
    $path.AddArc($x, $y, $diameter, $diameter, 180, 90)
    $path.AddArc($x + $width - $diameter, $y, $diameter, $diameter, 270, 90)
    $path.AddArc($x + $width - $diameter, $y + $height - $diameter, $diameter, $diameter, 0, 90)
    $path.AddArc($x, $y + $height - $diameter, $diameter, $diameter, 90, 90)
    $path.CloseFigure()
    return $path
}

function Fill-RoundedRectangle($g, $brush, [float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
    $path = Create-RoundedPath $x $y $w $h $r
    $g.FillPath($brush, $path)
    $path.Dispose()
}

function Draw-RoundedRectangle($g, $pen, [float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
    $path = Create-RoundedPath $x $y $w $h $r
    $g.DrawPath($pen, $path)
    $path.Dispose()
}

function Color-Hex($hex) {
    return [System.Drawing.ColorTranslator]::FromHtml($hex)
}

function Brush-Hex($hex) {
    return New-Object System.Drawing.SolidBrush((Color-Hex $hex))
}

function Pen-Hex($hex, [float]$width = 1.0) {
    return New-Object System.Drawing.Pen((Color-Hex $hex), $width)
}

# Base Theme Colors
$cBg = "#090D16"
$cSurface = "#101726"
$cContainerLow = "#131B2B"
$cContainerHigh = "#172033"
$cBorder = "#222F46"
$cBorderSoft = "#1A2538"
$cPrimary = "#6366F1"
$cPrimaryLight = "#818CF8"
$cPrimaryContainer = "#1E2240"
$cText = "#F8FAFC"
$cMuted = "#94A3B8"
$cDim = "#64748B"
$cGreen = "#10B981"
$cAmber = "#F59E0B"
$cRose = "#F43F5E"
$cSky = "#38BDF8"
$cPurple = "#8B5CF6"

# Fonts
$fTitleLarge = New-Object System.Drawing.Font("Segoe UI", 20, [System.Drawing.FontStyle]::Bold)
$fTitle = New-Object System.Drawing.Font("Segoe UI", 15, [System.Drawing.FontStyle]::Bold)
$fSubtitle = New-Object System.Drawing.Font("Segoe UI", 11.5, [System.Drawing.FontStyle]::Regular)
$fBodyBold = New-Object System.Drawing.Font("Segoe UI", 10.5, [System.Drawing.FontStyle]::Bold)
$fBody = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Regular)
$fSmallBold = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$fSmall = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Regular)
$fTimer = New-Object System.Drawing.Font("Segoe UI", 48, [System.Drawing.FontStyle]::Bold)

function Setup-Canvas([int]$w, [int]$h) {
    $bmp = New-Object System.Drawing.Bitmap($w, $h)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::ClearTypeGridFit
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.Clear((Color-Hex $cBg))
    return @($bmp, $g)
}

function Draw-WindowControls($g, [int]$w) {
    $pen = Pen-Hex $cMuted 1.2
    # Minimize
    $g.DrawLine($pen, ($w - 85), 18, ($w - 73), 18)
    # Maximize
    $g.DrawRectangle($pen, ($w - 55), 13, 11, 11)
    # Close
    $penClose = Pen-Hex "#EF4444" 1.3
    $g.DrawLine($penClose, ($w - 25), 13, ($w - 15), 23)
    $g.DrawLine($penClose, ($w - 15), 13, ($w - 25), 23)
    $pen.Dispose()
    $penClose.Dispose()
}

function Draw-Sidebar($g, [string]$activeName, [int]$height = 800) {
    $sbWidth = 230
    $bSurface = Brush-Hex $cSurface
    $pBorder = Pen-Hex $cBorderSoft 1
    
    # Background
    $g.FillRectangle($bSurface, 0, 0, $sbWidth, $height)
    $g.DrawLine($pBorder, $sbWidth, 0, $sbWidth, $height)
    
    # Brand
    $bIcon = Brush-Hex $cPrimary
    Fill-RoundedRectangle $g $bIcon 20 20 34 34 8
    $bWhite = Brush-Hex "#FFFFFF"
    $fBrandIcon = New-Object System.Drawing.Font("Segoe UI", 14, [System.Drawing.FontStyle]::Bold)
    $g.DrawString("L", $fBrandIcon, $bWhite, 30, 24)
    
    $fBrand = New-Object System.Drawing.Font("Segoe UI", 13.5, [System.Drawing.FontStyle]::Bold)
    $g.DrawString("LearnLoop", $fBrand, (Brush-Hex $cText), 62, 23)
    
    # AI Tag
    Fill-RoundedRectangle $g (Brush-Hex "#1E2240") 165 26 24 16 4
    $g.DrawString("AI", (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold)), (Brush-Hex $cPrimaryLight), 170, 27)
    
    $g.DrawLine($pBorder, 15, 66, ($sbWidth - 15), 66)
    
    # Section Label
    $g.DrawString("NAVEGAÇÃO", (New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)), (Brush-Hex $cDim), 20, 78)
    
    # Nav Items
    $items = @("Início", "Estudar", "Biblioteca", "Estatísticas", "Tutor IA")
    $icons = @("⌂", "📖", "📚", "📊", "✦")
    $y = 98
    for ($i = 0; $i -lt $items.Count; $i++) {
        $name = $items[$i]
        $isActive = ($name -eq $activeName)
        
        if ($isActive) {
            Fill-RoundedRectangle $g (Brush-Hex "#1E2438") 14 $y ($sbWidth - 28) 36 9
            Fill-RoundedRectangle $g (Brush-Hex $cPrimary) 18 ($y + 8) 3 20 1.5
            $g.DrawString($icons[$i], $fBodyBold, (Brush-Hex $cPrimaryLight), 28, ($y + 8))
            $g.DrawString($name, $fBodyBold, (Brush-Hex "#FFFFFF"), 52, ($y + 9))
            Fill-RoundedRectangle $g (Brush-Hex $cPrimaryLight) ($sbWidth - 28) ($y + 15) 5 5 2.5
        } else {
            $g.DrawString($icons[$i], $fBody, (Brush-Hex $cDim), 28, ($y + 8))
            $g.DrawString($name, $fBody, (Brush-Hex $cMuted), 52, ($y + 9))
        }
        $y += 42
    }
    
    # Bottom Section
    $bottomY = $height - 130
    $g.DrawLine($pBorder, 15, $bottomY, ($sbWidth - 15), $bottomY)
    
    $bottomItems = @(
        @{ Title = "Foco Pomodoro"; Icon = "⏱"; Color = $cMuted },
        @{ Title = "Níveis & Conquistas"; Icon = "🏆"; Color = $cAmber },
        @{ Title = "Configurações"; Icon = "⚙"; Color = $cMuted }
    )
    $by = $bottomY + 10
    foreach ($bi in $bottomItems) {
        $g.DrawString($bi.Icon, $fBody, (Brush-Hex $bi.Color), 24, $by)
        $g.DrawString($bi.Title, $fSmall, (Brush-Hex $cMuted), 48, ($by + 1))
        $by += 26
    }
    
    # Offline Badge
    Fill-RoundedRectangle $g (Brush-Hex $cContainerLow) 15 ($height - 35) ($sbWidth - 30) 24 6
    Draw-RoundedRectangle $g (Pen-Hex $cBorderSoft 1) 15 ($height - 35) ($sbWidth - 30) 24 6
    $g.DrawString("🔒 100% Offline • IA Local", (New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold)), (Brush-Hex $cMuted), 25, ($height - 30))
    
    $bSurface.Dispose()
    $pBorder.Dispose()
    $bIcon.Dispose()
    $bWhite.Dispose()
    $fBrandIcon.Dispose()
    $fBrand.Dispose()
}

# -------------------------------------------------------------
# 1. SCREENSHOT: home-desktop.png (1280x800)
# -------------------------------------------------------------
function Generate-HomeDesktop {
    $res = Setup-Canvas 1280 800
    $bmp = $res[0]; $g = $res[1]
    
    Draw-Sidebar $g "Início" 800
    Draw-WindowControls $g 1280
    
    $mainX = 260
    
    # Header
    $g.DrawString("Início", $fTitleLarge, (Brush-Hex $cText), $mainX, 24)
    $g.DrawString("•  Seus temas e sua próxima conquista.", $fSubtitle, (Brush-Hex $cDim), ($mainX + 90), 30)
    
    # Top Action Buttons
    Fill-RoundedRectangle $g (Brush-Hex $cContainerHigh) 1030 26 36 32 8
    $g.DrawString("⏱", $fBodyBold, (Brush-Hex $cText), 1040, 32)
    Fill-RoundedRectangle $g (Brush-Hex $cContainerHigh) 1076 26 36 32 8
    $g.DrawString("🏆", $fBodyBold, (Brush-Hex $cAmber), 1086, 32)
    Fill-RoundedRectangle $g (Brush-Hex $cContainerHigh) 1122 26 36 32 8
    $g.DrawString("⋯", $fBodyBold, (Brush-Hex $cText), 1133, 30)
    
    $g.DrawLine((Pen-Hex $cBorderSoft 1), $mainX, 68, 1240, 68)
    
    # Welcome & Level Row
    $g.DrawString("Seus estudos", (New-Object System.Drawing.Font("Segoe UI", 18, [System.Drawing.FontStyle]::Bold)), (Brush-Hex $cText), $mainX, 86)
    $g.DrawString("Escolha um tema e continue sua evolução.", $fBody, (Brush-Hex $cMuted), $mainX, 116)
    
    # Action Badges
    Fill-RoundedRectangle $g (Brush-Hex "#1C2438") 840 92 140 34 10
    Draw-RoundedRectangle $g (Pen-Hex "#2A3654" 1) 840 92 140 34 10
    $g.DrawString("⭐ Nível 5 • 1.450 XP", $fSmallBold, (Brush-Hex $cAmber), 850, 101)
    
    Fill-RoundedRectangle $g (Brush-Hex $cPrimary) 995 92 120 34 10
    $g.DrawString("+ Nova trilha", $fSmallBold, (Brush-Hex "#FFFFFF"), 1012, 101)
    
    Fill-RoundedRectangle $g (Brush-Hex $cContainerHigh) 1125 92 90 34 10
    Draw-RoundedRectangle $g (Pen-Hex $cBorder 1) 1125 92 90 34 10
    $g.DrawString("📅 Agenda", $fSmallBold, (Brush-Hex $cText), 1140, 101)
    
    # Search & Filter
    Fill-RoundedRectangle $g (Brush-Hex $cSurface) $mainX 150 780 40 10
    Draw-RoundedRectangle $g (Pen-Hex $cBorder 1) $mainX 150 780 40 10
    $g.DrawString("🔍", $fBody, (Brush-Hex $cDim), ($mainX + 12), 161)
    $g.DrawString("Buscar trilhas...", $fBody, (Brush-Hex $cDim), ($mainX + 38), 161)
    
    # View Mode Toggle
    Fill-RoundedRectangle $g (Brush-Hex $cContainerHigh) 1060 150 155 40 10
    Draw-RoundedRectangle $g (Pen-Hex $cBorder 1) 1060 150 155 40 10
    Fill-RoundedRectangle $g (Brush-Hex "#252F48") 1138 154 72 32 7
    $g.DrawString("☰ Lista", $fSmall, (Brush-Hex $cMuted), 1076, 162)
    $g.DrawString("☷ Grade", $fSmallBold, (Brush-Hex $cPrimaryLight), 1150, 162)
    
    # Filter Chips
    $chips = @(
        @{ Text = "★ Favoritas"; Color = $cAmber },
        @{ Text = "📁 3 Trilhas ativas"; Color = $cPrimaryLight },
        @{ Text = "📝 48 Exercícios"; Color = $cSky },
        @{ Text = "🗂️ 85 Flashcards"; Color = $cPurple }
    )
    $cx = $mainX
    foreach ($c in $chips) {
        $cLen = $c.Text.Length * 7.5 + 24
        Fill-RoundedRectangle $g (Brush-Hex $cContainerLow) $cx 202 $cLen 26 13
        Draw-RoundedRectangle $g (Pen-Hex $cBorderSoft 1) $cx 202 $cLen 26 13
        $g.DrawString($c.Text, $fSmallBold, (Brush-Hex $c.Color), ($cx + 10), 207)
        $cx += $cLen + 10
    }
    
    # Study Flow Cards (Grid of 3)
    $cards = @(
        @{
            Icon = "⚖️"; Category = "Direito"; Sub = "OAB & Concursos"
            Title = "Direito Constitucional: Garantias"
            Desc = "Princípios fundamentais, garantias individuais e remédios constitucionais (HC, MS, MI, HD)."
            Ex = "18 ex"; Cards = "32 cards"; Res = "4 res"; Pod = "2 pod"
            Fav = $true; TagColor = $cAmber
        },
        @{
            Icon = "💻"; Category = "Tecnologia"; Sub = "Ciência da Computação"
            Title = "Estruturas de Dados em Python"
            Desc = "Listas encadeadas, pilhas, filas, árvores binárias e análise de complexidade assintótica Big-O."
            Ex = "14 ex"; Cards = "25 cards"; Res = "3 res"; Pod = "3 vids"
            Fav = $true; TagColor = $cSky
        },
        @{
            Icon = "🌎"; Category = "Idiomas"; Sub = "B2 Upper-Intermediate"
            Title = "Inglês para Negócios & Conversação"
            Desc = "Vocabulário corporativo para reuniões executivas, phrasal verbs e apresentações em público."
            Ex = "16 ex"; Cards = "28 cards"; Res = "5 res"; Pod = "B2"
            Fav = $false; TagColor = $cGreen
        }
    )
    
    $cardW = 310; $cardH = 220; $cardY = 246
    for ($i = 0; $i -lt $cards.Count; $i++) {
        $cd = $cards[$i]
        $curX = $mainX + ($i * ($cardW + 20))
        
        # Card Background
        Fill-RoundedRectangle $g (Brush-Hex $cSurface) $curX $cardY $cardW $cardH 16
        Draw-RoundedRectangle $g (Pen-Hex $cBorder 1) $curX $cardY $cardW $cardH 16
        
        # Category Avatar
        Fill-RoundedRectangle $g (Brush-Hex "#162035") ($curX + 16) ($cardY + 16) 40 40 10
        Draw-RoundedRectangle $g (Pen-Hex "#263554" 1) ($curX + 16) ($cardY + 16) 40 40 10
        $g.DrawString($cd.Icon, (New-Object System.Drawing.Font("Segoe UI", 14)), (Brush-Hex $cText), ($curX + 23), ($cardY + 22))
        
        # Category Subtitle & Favorite
        $g.DrawString($cd.Sub, $fSmallBold, (Brush-Hex $cPrimaryLight), ($curX + 66), ($cardY + 18))
        $favStar = if ($cd.Fav) { "★" } else { "☆" }
        $favColor = if ($cd.Fav) { $cAmber } else { $cDim }
        $g.DrawString($favStar, $fBodyBold, (Brush-Hex $favColor), ($curX + $cardW - 44), ($cardY + 18))
        $g.DrawString("⋯", $fBodyBold, (Brush-Hex $cDim), ($curX + $cardW - 25), ($cardY + 18))
        
        # Title
        $g.DrawString($cd.Title, $fBodyBold, (Brush-Hex $cText), ($curX + 66), ($cardY + 34))
        
        # Description
        $rectDesc = New-Object System.Drawing.RectangleF(($curX + 16), ($cardY + 68), ($cardW - 32), 60)
        $g.DrawString($cd.Desc, $fBody, (Brush-Hex $cMuted), $rectDesc)
        
        # Resource Pills
        $pills = @(
            @{ T = $cd.Ex; C = $cSky },
            @{ T = $cd.Cards; C = $cPurple },
            @{ T = $cd.Res; C = $cGreen },
            @{ T = $cd.Pod; C = $cAmber }
        )
        $px = $curX + 16
        foreach ($p in $pills) {
            $pLen = $p.T.Length * 6.5 + 14
            Fill-RoundedRectangle $g (Brush-Hex $cContainerLow) $px ($cardY + 140) $pLen 22 6
            Draw-RoundedRectangle $g (Pen-Hex $cBorderSoft 1) $px ($cardY + 140) $pLen 22 6
            $g.DrawString($p.T, $fSmall, (Brush-Hex $p.C), ($px + 6), ($cardY + 144))
            $px += $pLen + 6
        }
        
        # Bottom Card Button
        Fill-RoundedRectangle $g (Brush-Hex "#19223A") ($curX + 16) ($cardY + 174) ($cardW - 32) 32 8
        $g.DrawString("Continuar Estudo →", $fSmallBold, (Brush-Hex $cPrimaryLight), ($curX + 105), ($cardY + 182))
    }
    
    # Lower Section: Motivational & Quick Stats
    $lowY = 490
    Fill-RoundedRectangle $g (Brush-Hex $cSurface) $mainX $lowY 970 270 16
    Draw-RoundedRectangle $g (Pen-Hex $cBorder 1) $mainX $lowY 970 270 16
    
    $g.DrawString("Rotina Semanal & Metas de Estudo", $fTitle, (Brush-Hex $cText), ($mainX + 24), ($lowY + 20))
    $g.DrawString("12 dias seguidos estudando • Meta semanal: 5 de 7 dias concluídos", $fSubtitle, (Brush-Hex $cMuted), ($mainX + 24), ($lowY + 48))
    
    # 4 Quick Stat Metric Cards
    $statCards = @(
        @{ Title = "Horas Dedicadas"; Val = "24h 30m"; Sub = "+18% vs semana anterior"; Color = $cPrimaryLight },
        @{ Title = "Exercícios Resolvidos"; Val = "124"; Sub = "87% de precisão geral"; Color = $cSky },
        @{ Title = "Cards no Longo Prazo"; Val = "342"; Sub = "Repetição Leitner em dia"; Color = $cPurple },
        @{ Title = "Sessões Pomodoro"; Val = "18"; Sub = "450 min de foco total"; Color = $cAmber }
    )
    $scW = 215; $scY = $lowY + 85
    for ($k = 0; $k -lt $statCards.Count; $k++) {
        $st = $statCards[$k]
        $stX = $mainX + 24 + ($k * ($scW + 24))
        Fill-RoundedRectangle $g (Brush-Hex $cContainerLow) $stX $scY $scW 150 12
        Draw-RoundedRectangle $g (Pen-Hex $cBorderSoft 1) $stX $scY $scW 150 12
        
        $g.DrawString($st.Title, $fSmallBold, (Brush-Hex $cDim), ($stX + 16), ($scY + 16))
        $g.DrawString($st.Val, $fTitleLarge, (Brush-Hex $st.Color), ($stX + 16), ($scY + 42))
        $g.DrawString($st.Sub, $fSmall, (Brush-Hex $cMuted), ($stX + 16), ($scY + 95))
    }
    
    $bmp.Save("screenshots/home-desktop.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Save("screenshots/simulado-inicio.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
    Write-Host "Created home-desktop.png & simulado-inicio.png"
}

# -------------------------------------------------------------
# 2. SCREENSHOT: simulado-exercicios.png (960x600)
# -------------------------------------------------------------
function Generate-Exercicios {
    $res = Setup-Canvas 960 600
    $bmp = $res[0]; $g = $res[1]
    Draw-WindowControls $g 960
    
    # Header App Bar
    $g.DrawString("Estudar • Pratique e teste seus conhecimentos", $fTitle, (Brush-Hex $cText), 24, 20)
    $g.DrawLine((Pen-Hex $cBorderSoft 1), 0, 56, 960, 56)
    
    # Segmented Pill Bar
    Fill-RoundedRectangle $g (Brush-Hex $cContainerLow) 24 68 410 36 10
    Draw-RoundedRectangle $g (Pen-Hex $cBorderSoft 1) 24 68 410 36 10
    
    # Active tab: Exercicios
    Fill-RoundedRectangle $g (Brush-Hex "#232F46") 26 70 100 32 8
    $g.DrawString("📝 Exercícios", $fSmallBold, (Brush-Hex $cPrimaryLight), 36, 78)
    $g.DrawString("🗂️ Flashcards", $fSmall, (Brush-Hex $cMuted), 140, 78)
    $g.DrawString("🎬 Aulas", $fSmall, (Brush-Hex $cMuted), 242, 78)
    $g.DrawString("⚖️ Direito", $fSmall, (Brush-Hex $cMuted), 324, 78)
    
    # Filter pill on right
    Fill-RoundedRectangle $g (Brush-Hex $cSurface) 680 68 256 36 10
    Draw-RoundedRectangle $g (Pen-Hex $cBorder 1) 680 68 256 36 10
    $g.DrawString("Trilha: Direito Constitucional ▾", $fSmallBold, (Brush-Hex $cText), 700, 78)
    
    # Question Card Container
    $cardY = 120
    Fill-RoundedRectangle $g (Brush-Hex $cSurface) 24 $cardY 912 455 16
    Draw-RoundedRectangle $g (Pen-Hex $cBorder 1) 24 $cardY 912 455 16
    
    # Progress & Difficulty
    $g.DrawString("QUESTÃO 04 DE 10", $fSmallBold, (Brush-Hex $cPrimaryLight), 44, ($cardY + 20))
    Fill-RoundedRectangle $g (Brush-Hex "#2A2312") 810 ($cardY + 18) 105 24 6
    $g.DrawString("● Média (OAB)", $fSmallBold, (Brush-Hex $cAmber), 820, ($cardY + 22))
    
    # Question Statement
    $qText = "Conforme o artigo 5º da Constituição Federal de 1988 a respeito dos direitos e garantias fundamentais individuais e coletivos, assinale a assertiva juridicamente correta:"
    $rectQ = New-Object System.Drawing.RectangleF(44, ($cardY + 46), 840, 48)
    $g.DrawString($qText, $fBodyBold, (Brush-Hex $cText), $rectQ)
    
    # Options
    $optY = $cardY + 104
    $options = @(
        @{ L = "A"; T = "A prática do racismo constitui crime inafiançável e imprescritível, sujeito à pena de reclusão nos termos da lei."; Correct = $true },
        @{ L = "B"; T = "A criação de associações e, na forma da lei, a de cooperativas dependem de autorização prévia estatal."; Correct = $false },
        @{ L = "C"; T = "A casa é asilo inviolável do indivíduo, não podendo nela penetrar mesmo em caso de flagrante delito sem mandado."; Correct = $false },
        @{ L = "D"; T = "Nenhuma pena passará da pessoa do condenado, não podendo a obrigação de reparar o dano ser estendida aos sucessores."; Correct = $false }
    )
    
    foreach ($opt in $options) {
        $boxBg = if ($opt.Correct) { "#0E2A1E" } else { $cContainerLow }
        $boxBorder = if ($opt.Correct) { $cGreen } else { $cBorderSoft }
        $letterColor = if ($opt.Correct) { $cGreen } else { $cPrimaryLight }
        
        Fill-RoundedRectangle $g (Brush-Hex $boxBg) 44 $optY 840 50 10
        Draw-RoundedRectangle $g (Pen-Hex $boxBorder 1.2) 44 $optY 840 50 10
        
        # Option letter badge
        Fill-RoundedRectangle $g (Brush-Hex "#162032") 56 ($optY + 11) 28 28 6
        $g.DrawString($opt.L, $fBodyBold, (Brush-Hex $letterColor), 64, ($optY + 16))
        
        $rectOpt = New-Object System.Drawing.RectangleF(94, ($optY + 14), 740, 30)
        $g.DrawString($opt.T, $fBody, (Brush-Hex $cText), $rectOpt)
        
        if ($opt.Correct) {
            $g.DrawString("✓", $fBodyBold, (Brush-Hex $cGreen), 856, ($optY + 16))
        }
        
        $optY += 58
    }
    
    # Feedback & Action
    Fill-RoundedRectangle $g (Brush-Hex "#092418") 44 ($cardY + 346) 660 48 10
    Draw-RoundedRectangle $g (Pen-Hex $cGreen 1) 44 ($cardY + 346) 660 48 10
    $g.DrawString("✓ Resposta Correta! Art. 5º, XLII da CF/88 — 'a prática do racismo constitui crime inafiançável e imprescritível'.", $fBody, (Brush-Hex "#A7F3D0"), 56, ($cardY + 361))
    
    Fill-RoundedRectangle $g (Brush-Hex $cPrimary) 720 ($cardY + 346) 164 48 10
    $g.DrawString("Próxima Questão →", $fSmallBold, (Brush-Hex "#FFFFFF"), 742, ($cardY + 361))
    
    # Bottom Stats
    $g.DrawString("Acertos nesta sessão: 3/4 (75%) • Modo Memória Muscular Ativo", $fSmall, (Brush-Hex $cDim), 44, ($cardY + 418))
    
    $bmp.Save("screenshots/simulado-exercicios.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Save("screenshots/study-desktop.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
    Write-Host "Created simulado-exercicios.png & study-desktop.png"
}

# -------------------------------------------------------------
# 3. SCREENSHOT: simulado-flashcards.png (960x600)
# -------------------------------------------------------------
function Generate-Flashcards {
    $res = Setup-Canvas 960 600
    $bmp = $res[0]; $g = $res[1]
    Draw-WindowControls $g 960
    
    $g.DrawString("Flashcards • Repetição Espaçada Inteligente", $fTitle, (Brush-Hex $cText), 24, 20)
    $g.DrawLine((Pen-Hex $cBorderSoft 1), 0, 56, 960, 56)
    
    # Segmented Tab
    Fill-RoundedRectangle $g (Brush-Hex $cContainerLow) 24 68 410 36 10
    Draw-RoundedRectangle $g (Pen-Hex $cBorderSoft 1) 24 68 410 36 10
    $g.DrawString("📝 Exercícios", $fSmall, (Brush-Hex $cMuted), 36, 78)
    Fill-RoundedRectangle $g (Brush-Hex "#232F46") 134 70 102 32 8
    $g.DrawString("🗂️ Flashcards", $fSmallBold, (Brush-Hex $cPrimaryLight), 144, 78)
    $g.DrawString("🎬 Aulas", $fSmall, (Brush-Hex $cMuted), 248, 78)
    $g.DrawString("⚖️ Direito", $fSmall, (Brush-Hex $cMuted), 328, 78)
    
    # Progress Bar
    $g.DrawString("Card 14 de 32 • Trilha: Direito Tributário", $fSmallBold, (Brush-Hex $cMuted), 600, 72)
    Fill-RoundedRectangle $g (Brush-Hex $cContainerLow) 600 90 336 8 4
    Fill-RoundedRectangle $g (Brush-Hex $cPrimary) 600 90 147 8 4
    
    # Flashcard Card (Front/Back)
    $fcY = 120
    Fill-RoundedRectangle $g (Brush-Hex $cSurface) 140 $fcY 680 340 18
    Draw-RoundedRectangle $g (Pen-Hex $cBorder 1.2) 140 $fcY 680 340 18
    
    # Front Question tag
    Fill-RoundedRectangle $g (Brush-Hex "#192238") 165 ($fcY + 20) 70 24 6
    $g.DrawString("FRENTE", $fSmallBold, (Brush-Hex $cPrimaryLight), 177, ($fcY + 24))
    
    $fQ = "O que estabelece o Princípio da Anterioridade Nonagesimal (Noventena) no Direito Tributário?"
    $rectFQ = New-Object System.Drawing.RectangleF(165, ($fcY + 54), 630, 48)
    $g.DrawString($fQ, $fTitle, (Brush-Hex $cText), $rectFQ)
    
    $g.DrawLine((Pen-Hex $cBorderSoft 1), 165, ($fcY + 115), 795, ($fcY + 115))
    
    # Back Answer tag
    Fill-RoundedRectangle $g (Brush-Hex "#0E2A1E") 165 ($fcY + 130) 65 24 6
    $g.DrawString("VERSO", $fSmallBold, (Brush-Hex $cGreen), 177, ($fcY + 134))
    
    $fA = "Veda a cobrança de tributos antes de decorridos 90 (noventa) dias da data em que haja sido publicada a lei que os instituiu ou aumentou (Art. 150, III, c da CF/88)."
    $rectFA = New-Object System.Drawing.RectangleF(165, ($fcY + 164), 630, 60)
    $g.DrawString($fA, $fSubtitle, (Brush-Hex "#E2E8F0"), $rectFA)
    
    $fTip = "💡 Dica de Prova: Aplica-se conjuntamente com a anterioridade de exercício, salvo exceções constitucionais expressas (ex: IPI, ICMS-Combustíveis)."
    $rectTip = New-Object System.Drawing.RectangleF(165, ($fcY + 235), 630, 40)
    $g.DrawString($fTip, $fSmall, (Brush-Hex $cAmber), $rectTip)
    
    # Recall Level Buttons
    $btnY = 480
    $g.DrawString("Como foi lembrar desta resposta?", $fSmallBold, (Brush-Hex $cDim), 140, ($btnY - 18))
    
    # Button 1: Dificil
    Fill-RoundedRectangle $g (Brush-Hex "#2A1515") 140 $btnY 155 46 10
    Draw-RoundedRectangle $g (Pen-Hex "#6A2222" 1) 140 $btnY 155 46 10
    $g.DrawString("🔴 Errei / Difícil", $fSmallBold, (Brush-Hex $cRose), 165, ($btnY + 14))
    
    # Button 2: Bom
    Fill-RoundedRectangle $g (Brush-Hex "#2E2412") 315 $btnY 155 46 10
    Draw-RoundedRectangle $g (Pen-Hex "#6E5218" 1) 315 $btnY 155 46 10
    $g.DrawString("🟡 Bom (+2 dias)", $fSmallBold, (Brush-Hex $cAmber), 340, ($btnY + 14))
    
    # Button 3: Facil
    Fill-RoundedRectangle $g (Brush-Hex "#102F20") 490 $btnY 155 46 10
    Draw-RoundedRectangle $g (Pen-Hex "#1D643E" 1) 490 $btnY 155 46 10
    $g.DrawString("🟢 Fácil (+6 dias)", $fSmallBold, (Brush-Hex $cGreen), 515, ($btnY + 14))
    
    # Button 4: Dominado
    Fill-RoundedRectangle $g (Brush-Hex $cPrimary) 665 $btnY 155 46 10
    $g.DrawString("⭐ Dominado (+15d)", $fSmallBold, (Brush-Hex "#FFFFFF"), 685, ($btnY + 14))
    
    $bmp.Save("screenshots/simulado-flashcards.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
    Write-Host "Created simulado-flashcards.png"
}

# -------------------------------------------------------------
# 4. SCREENSHOT: simulado-tutor-ia.png (960x600)
# -------------------------------------------------------------
function Generate-TutorIA {
    $res = Setup-Canvas 960 600
    $bmp = $res[0]; $g = $res[1]
    Draw-WindowControls $g 960
    
    $g.DrawString("Tutor Pedagógico IA • Gemma 4 Local Offline", $fTitle, (Brush-Hex $cText), 24, 20)
    Fill-RoundedRectangle $g (Brush-Hex "#0E2A1E") 520 22 170 24 6
    $g.DrawString("● Motor Ativo (No Aparelho)", $fSmallBold, (Brush-Hex $cGreen), 530, 26)
    
    $g.DrawLine((Pen-Hex $cBorderSoft 1), 0, 56, 960, 56)
    
    # Activity Selector Chips
    $activities = @(
        @{ T = "🗺️ Mapa Conceitual"; A = $false },
        @{ T = "❓ Simulado Interativo"; A = $false },
        @{ T = "💡 Exemplo Guiado"; A = $true },
        @{ T = "🔍 Encontre o Erro"; A = $false },
        @{ T = "⚖️ Compare Conceitos"; A = $false }
    )
    $ax = 24
    foreach ($act in $activities) {
        $aLen = $act.T.Length * 7.5 + 20
        $bg = if ($act.A) { "#232F46" } else { $cContainerLow }
        $col = if ($act.A) { $cPrimaryLight } else { $cMuted }
        Fill-RoundedRectangle $g (Brush-Hex $bg) $ax 68 $aLen 28 8
        $g.DrawString($act.T, $fSmallBold, (Brush-Hex $col), ($ax + 10), 74)
        $ax += $aLen + 8
    }
    
    # Chat Area
    $chatY = 110
    
    # 1. User Message
    Fill-RoundedRectangle $g (Brush-Hex "#222D46") 460 $chatY 476 56 12
    $g.DrawString("Pode me explicar a diferença entre Recursão e Iteração com um exemplo em Python?", $fBodyBold, (Brush-Hex $cText), 475, ($chatY + 10))
    $g.DrawString("Você • há 2 min", $fSmall, (Brush-Hex $cDim), 840, ($chatY + 34))
    
    # 2. Assistant Response
    $aiY = $chatY + 74
    Fill-RoundedRectangle $g (Brush-Hex $cSurface) 24 $aiY 912 330 16
    Draw-RoundedRectangle $g (Pen-Hex $cBorder 1) 24 $aiY 912 330 16
    
    # Avatar
    Fill-RoundedRectangle $g (Brush-Hex $cPrimary) 44 ($aiY + 18) 32 32 8
    $g.DrawString("✦", $fBodyBold, (Brush-Hex "#FFFFFF"), 53, ($aiY + 24))
    $g.DrawString("Tutor Gemma 4 • Atividade: Exemplo Guiado", $fBodyBold, (Brush-Hex $cPrimaryLight), 88, ($aiY + 22))
    $g.DrawString("100% processado no hardware local via LiteRT-LM", $fSmall, (Brush-Hex $cDim), 88, ($aiY + 40))
    
    $explanation = "Excelente pergunta! Na programação, tanto recursão quanto iteração resolvem problemas que se repetem, mas com abordagens diferentes:"
    $g.DrawString($explanation, $fBody, (Brush-Hex $cText), 44, ($aiY + 68))
    
    # Code snippet comparison box
    Fill-RoundedRectangle $g (Brush-Hex "#060A12") 44 ($aiY + 98) 870 140 10
    Draw-RoundedRectangle $g (Pen-Hex $cBorderSoft 1) 44 ($aiY + 98) 870 140 10
    
    # Python code text
    $fCode = New-Object System.Drawing.Font("Consolas", 9.5)
    $g.DrawString("# 1. ITERAÇÃO (laço for - consome O(1) memória adicional):", $fCode, (Brush-Hex $cDim), 56, ($aiY + 108))
    $g.DrawString("def fatorial_iterativo(n):", $fCode, (Brush-Hex $cSky), 56, ($aiY + 124))
    $g.DrawString("    total = 1", $fCode, (Brush-Hex $cMuted), 56, ($aiY + 140))
    $g.DrawString("    for i in range(2, n + 1): total *= i; return total", $fCode, (Brush-Hex $cMuted), 56, ($aiY + 156))
    $g.DrawString("# 2. RECURSÃO (auto-chamada com caso base - consome O(n) na pilha):", $fCode, (Brush-Hex $cDim), 56, ($aiY + 180))
    $g.DrawString("def fatorial_recursivo(n):", $fCode, (Brush-Hex $cGreen), 56, ($aiY + 196))
    $g.DrawString("    return 1 if n <= 1 else n * fatorial_recursivo(n - 1)", $fCode, (Brush-Hex $cMuted), 56, ($aiY + 212))
    
    # Pedagogical Tip
    $g.DrawString("💡 Dica do Tutor: Para estruturas como árvores, a recursão é muito mais legível. Para repetições numéricas simples, prefira iteração.", $fSmallBold, (Brush-Hex $cAmber), 44, ($aiY + 252))
    $g.DrawString("Tente agora: 'O que aconteceria no fatorial_recursivo sem o caso base n <= 1?'", $fBodyBold, (Brush-Hex $cPrimaryLight), 44, ($aiY + 280))
    
    # Bottom Input Bar
    $inY = 525
    Fill-RoundedRectangle $g (Brush-Hex $cSurface) 24 $inY 912 50 12
    Draw-RoundedRectangle $g (Pen-Hex $cBorder 1) 24 $inY 912 50 12
    $g.DrawString("Pergunte ao tutor local offline ou envie sua resposta...", $fBody, (Brush-Hex $cDim), 44, ($inY + 16))
    
    Fill-RoundedRectangle $g (Brush-Hex $cPrimary) 870 ($inY + 8) 54 34 8
    $g.DrawString("➤", $fBodyBold, (Brush-Hex "#FFFFFF"), 890, ($inY + 15))
    
    $bmp.Save("screenshots/simulado-tutor-ia.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
    Write-Host "Created simulado-tutor-ia.png"
}

# -------------------------------------------------------------
# 5. SCREENSHOT: simulado-pomodoro.png (960x600)
# -------------------------------------------------------------
function Generate-Pomodoro {
    $res = Setup-Canvas 960 600
    $bmp = $res[0]; $g = $res[1]
    Draw-WindowControls $g 960
    
    $g.DrawString("Sessão de Foco Pomodoro", $fTitle, (Brush-Hex $cText), 24, 20)
    $g.DrawLine((Pen-Hex $cBorderSoft 1), 0, 56, 960, 56)
    
    # Center Card
    $cY = 80
    Fill-RoundedRectangle $g (Brush-Hex $cSurface) 160 $cY 640 480 20
    Draw-RoundedRectangle $g (Pen-Hex $cBorder 1) 160 $cY 640 480 20
    
    # Current Trilha Focus
    Fill-RoundedRectangle $g (Brush-Hex $cContainerLow) 280 ($cY + 30) 400 36 10
    $g.DrawString("Foco: Direito Constitucional • OAB", $fSmallBold, (Brush-Hex $cPrimaryLight), 350, ($cY + 40))
    
    # Big Timer Circle
    $circleX = 360; $circleY = $cY + 95; $circleD = 240
    $penCircleBg = Pen-Hex "#162035" 14
    $penCircleFg = Pen-Hex $cPrimary 14
    $g.DrawEllipse($penCircleBg, $circleX, $circleY, $circleD, $circleD)
    $g.DrawArc($penCircleFg, $circleX, $circleY, $circleD, $circleD, 270, 240) # 75% complete
    
    # Timer Text inside Circle
    $g.DrawString("18:42", $fTimer, (Brush-Hex $cText), 400, ($circleY + 70))
    $g.DrawString("Sessão 25 minutos • Ciclo 3 de 4", $fSmallBold, (Brush-Hex $cMuted), 390, ($circleY + 150))
    
    # Cycles Pill Indicators
    $pillsX = 425; $pillsY = $cY + 360
    $g.DrawString("🍅 🍅 🍅 ⚪", (New-Object System.Drawing.Font("Segoe UI", 16)), (Brush-Hex $cText), $pillsX, $pillsY)
    
    # Controls
    $ctrlY = $cY + 410
    Fill-RoundedRectangle $g (Brush-Hex $cContainerHigh) 310 $ctrlY 100 44 10
    $g.DrawString("↺ Reiniciar", $fSmallBold, (Brush-Hex $cMuted), 325, ($ctrlY + 14))
    
    Fill-RoundedRectangle $g (Brush-Hex $cPrimary) 430 $ctrlY 100 44 10
    $g.DrawString("❚❚ Pausar", $fSmallBold, (Brush-Hex "#FFFFFF"), 450, ($ctrlY + 14))
    
    Fill-RoundedRectangle $g (Brush-Hex $cContainerHigh) 550 $ctrlY 100 44 10
    $g.DrawString("⏭ Pular", $fSmallBold, (Brush-Hex $cMuted), 575, ($ctrlY + 14))
    
    $bmp.Save("screenshots/simulado-pomodoro.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
    Write-Host "Created simulado-pomodoro.png"
}

# -------------------------------------------------------------
# 6. SCREENSHOT: simulado-biblioteca.png (960x600)
# -------------------------------------------------------------
function Generate-Biblioteca {
    $res = Setup-Canvas 960 600
    $bmp = $res[0]; $g = $res[1]
    Draw-WindowControls $g 960
    
    $g.DrawString("Biblioteca • Textos, Resumos e Podcasts", $fTitle, (Brush-Hex $cText), 24, 20)
    $g.DrawLine((Pen-Hex $cBorderSoft 1), 0, 56, 960, 56)
    
    # Tab Bar
    Fill-RoundedRectangle $g (Brush-Hex $cContainerLow) 24 68 280 36 10
    Fill-RoundedRectangle $g (Brush-Hex "#232F46") 26 70 135 32 8
    $g.DrawString("📄 Textos & Resumos", $fSmallBold, (Brush-Hex $cPrimaryLight), 36, 78)
    $g.DrawString("🎙️ Podcasts", $fSmall, (Brush-Hex $cMuted), 185, 78)
    
    # Import button
    Fill-RoundedRectangle $g (Brush-Hex $cPrimary) 760 68 176 36 10
    $g.DrawString("📥 Importar PDF / TXT", $fSmallBold, (Brush-Hex "#FFFFFF"), 780, 78)
    
    # Left Column: List of Summaries
    $listY = 120
    $summaries = @(
        @{ Title = "Direitos e Garantias Fundamentais"; Date = "Hoje, 14:20"; Words = "1.250 palavras"; A = $true },
        @{ Title = "Estruturas de Dados: Listas e Pilhas"; Date = "Ontem, 09:15"; Words = "2.100 palavras"; A = $false },
        @{ Title = "Business English: Phrasal Verbs"; Date = "20 Nov, 18:00"; Words = "980 palavras"; A = $false },
        @{ Title = "Seguridade Social no Brasil"; Date = "18 Nov, 11:30"; Words = "1.800 palavras"; A = $false }
    )
    
    $sy = $listY
    foreach ($s in $summaries) {
        $bg = if ($s.A) { "#1A253C" } else { $cSurface }
        $bc = if ($s.A) { $cPrimaryLight } else { $cBorder }
        Fill-RoundedRectangle $g (Brush-Hex $bg) 24 $sy 300 95 12
        Draw-RoundedRectangle $g (Pen-Hex $bc 1) 24 $sy 300 95 12
        
        $g.DrawString($s.Title, $fBodyBold, (Brush-Hex $cText), 40, ($sy + 14))
        $g.DrawString("📅 " + $s.Date + " • " + $s.Words, $fSmall, (Brush-Hex $cDim), 40, ($sy + 42))
        
        Fill-RoundedRectangle $g (Brush-Hex $cContainerLow) 40 ($sy + 64) 90 20 5
        $g.DrawString("PDF Extraído", $fSmall, (Brush-Hex $cMuted), 48, ($sy + 67))
        
        $sy += 110
    }
    
    # Right Column: Document Reader View
    $readX = 345
    Fill-RoundedRectangle $g (Brush-Hex $cSurface) $readX $listY 590 455 16
    Draw-RoundedRectangle $g (Pen-Hex $cBorder 1) $readX $listY 590 455 16
    
    $g.DrawString("Direitos e Garantias Fundamentais", $fTitle, (Brush-Hex $cText), ($readX + 30), ($listY + 24))
    $g.DrawString("Resumo gerado pelo LearnLoop com base na CF/88 e doutrina aplicada", $fSmall, (Brush-Hex $cMuted), ($readX + 30), ($listY + 54))
    
    $g.DrawLine((Pen-Hex $cBorderSoft 1), ($readX + 30), ($listY + 76), ($readX + 560), ($listY + 76))
    
    $p1 = "1. Conceito e Classificação: Os direitos fundamentais são prerrogativas jurídicas indispensáveis à dignidade humana, consagrados formalmente no ordenamento jurídico pátrio."
    $rectP1 = New-Object System.Drawing.RectangleF(($readX + 30), ($listY + 92), 530, 48)
    $g.DrawString($p1, $fBody, (Brush-Hex $cText), $rectP1)
    
    $p2 = "2. Características Principais: Inalienabilidade, imprescritibilidade, irrenunciabilidade e aplicabilidade imediata de suas normas definidoras (Art. 5º, § 1º)."
    $rectP2 = New-Object System.Drawing.RectangleF(($readX + 30), ($listY + 150), 530, 48)
    $g.DrawString($p2, $fBody, (Brush-Hex $cText), $rectP2)
    
    # Highlight Box
    Fill-RoundedRectangle $g (Brush-Hex "#162035") ($readX + 30) ($listY + 215) 530 85 10
    Draw-RoundedRectangle $g (Pen-Hex $cPrimary 1) ($readX + 30) ($listY + 215) 530 85 10
    $g.DrawString("📌 Remédios Constitucionais Essenciais:", $fBodyBold, (Brush-Hex $cPrimaryLight), ($readX + 44), ($listY + 226))
    $g.DrawString("• Habeas Corpus: Protege a liberdade de locomoção em caso de ilegalidade.`n• Mandado de Segurança: Protege direito líquido e certo não amparado por HC.", $fBody, (Brush-Hex "#CBD5E1"), ($readX + 44), ($listY + 248))
    
    # Bottom Actions
    Fill-RoundedRectangle $g (Brush-Hex $cPrimary) ($readX + 30) ($listY + 390) 240 40 10
    $g.DrawString("⚡ Gerar Flashcards deste Texto", $fSmallBold, (Brush-Hex "#FFFFFF"), ($readX + 50), ($listY + 402))
    
    Fill-RoundedRectangle $g (Brush-Hex $cContainerHigh) ($readX + 285) ($listY + 390) 200 40 10
    $g.DrawString("🎙️ Ouvir Áudio Didático", $fSmallBold, (Brush-Hex $cMuted), ($readX + 320), ($listY + 402))
    
    $bmp.Save("screenshots/simulado-biblioteca.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
    Write-Host "Created simulado-biblioteca.png"
}

# -------------------------------------------------------------
# 7. SCREENSHOT: simulado-estatisticas.png (960x600)
# -------------------------------------------------------------
function Generate-Estatisticas {
    $res = Setup-Canvas 960 600
    $bmp = $res[0]; $g = $res[1]
    Draw-WindowControls $g 960
    
    $g.DrawString("Estatísticas & Evolução do Aprendizado", $fTitle, (Brush-Hex $cText), 24, 20)
    $g.DrawLine((Pen-Hex $cBorderSoft 1), 0, 56, 960, 56)
    
    # 4 Overview Cards
    $stY = 75
    $stats = @(
        @{ T = "Tempo Total"; V = "36h 40m"; S = "+4.5h nesta semana"; C = $cPrimaryLight },
        @{ T = "Aproveitamento"; V = "89.4%"; S = "Em 214 exercícios"; C = $cGreen },
        @{ T = "Retenção"; V = "92%"; S = "Repetição espaçada"; C = $cPurple },
        @{ T = "Dias Ativos"; V = "14 dias"; S = "Ofensiva contínua 🔥"; C = $cAmber }
    )
    $w = 215
    for ($i = 0; $i -lt $stats.Count; $i++) {
        $st = $stats[$i]
        $sx = 24 + ($i * ($w + 17))
        Fill-RoundedRectangle $g (Brush-Hex $cSurface) $sx $stY $w 110 14
        Draw-RoundedRectangle $g (Pen-Hex $cBorder 1) $sx $stY $w 110 14
        $g.DrawString($st.T, $fSmallBold, (Brush-Hex $cDim), ($sx + 16), ($stY + 16))
        $g.DrawString($st.V, $fTitleLarge, (Brush-Hex $st.C), ($sx + 16), ($stY + 40))
        $g.DrawString($st.S, $fSmall, (Brush-Hex $cMuted), ($sx + 16), ($stY + 80))
    }
    
    # Weekly Activity Chart
    $chY = 205
    Fill-RoundedRectangle $g (Brush-Hex $cSurface) 24 $chY 560 370 16
    Draw-RoundedRectangle $g (Pen-Hex $cBorder 1) 24 $chY 560 370 16
    
    $g.DrawString("Horas de Estudo Diárias (Últimos 7 dias)", $fBodyBold, (Brush-Hex $cText), 44, ($chY + 20))
    
    # Bars
    $days = @(
        @{ D = "Seg"; H = 4.2 },
        @{ D = "Ter"; H = 5.0 },
        @{ D = "Qua"; H = 3.5 },
        @{ D = "Qui"; H = 6.2 },
        @{ D = "Sex"; H = 4.8 },
        @{ D = "Sáb"; H = 7.0 },
        @{ D = "Dom"; H = 5.5 }
    )
    $maxH = 7.0
    $bx = 65; $baseBarY = $chY + 310
    foreach ($d in $days) {
        $barHeight = [int](($d.H / $maxH) * 200)
        $barY = $baseBarY - $barHeight
        
        # Bar background
        Fill-RoundedRectangle $g (Brush-Hex "#162035") $bx ($baseBarY - 200) 44 200 6
        # Active bar
        Fill-RoundedRectangle $g (Brush-Hex $cPrimary) $bx $barY 44 $barHeight 6
        
        $g.DrawString(($d.H.ToString("0.0") + "h"), $fSmall, (Brush-Hex $cPrimaryLight), ($bx + 7), ($barY - 18))
        $g.DrawString($d.D, $fSmallBold, (Brush-Hex $cMuted), ($bx + 10), ($baseBarY + 10))
        $bx += 72
    }
    
    # Badges & Achievements (Right Column)
    $achX = 605
    Fill-RoundedRectangle $g (Brush-Hex $cSurface) $achX $chY 330 370 16
    Draw-RoundedRectangle $g (Pen-Hex $cBorder 1) $achX $chY 330 370 16
    
    $g.DrawString("Conquistas & Nível", $fBodyBold, (Brush-Hex $cText), ($achX + 20), ($chY + 20))
    
    # Level Bar
    Fill-RoundedRectangle $g (Brush-Hex $cContainerLow) ($achX + 20) ($chY + 54) 290 50 10
    $g.DrawString("Nível 5 • Estudioso Mestre", $fSmallBold, (Brush-Hex $cAmber), ($achX + 32), ($chY + 62))
    Fill-RoundedRectangle $g (Brush-Hex "#253452") ($achX + 32) ($chY + 84) 266 8 4
    Fill-RoundedRectangle $g (Brush-Hex $cAmber) ($achX + 32) ($chY + 84) 190 8 4
    
    # Badges list
    $badges = @(
        @{ I = "🔥"; T = "Foco Absoluto"; D = "10 sessões Pomodoro seguidas"; C = $cAmber },
        @{ I = "⚡"; T = "Velocidade da Luz"; D = "50 flashcards no modo rápido"; C = $cSky },
        @{ I = "🧠"; T = "Memória de Ferro"; D = "90% de acertos em simulado"; C = $cGreen },
        @{ I = "📚"; T = "Leitor Ávido"; D = "5 resumos lidos no mês"; C = $cPurple }
    )
    $by = $chY + 120
    foreach ($b in $badges) {
        Fill-RoundedRectangle $g (Brush-Hex $cContainerLow) ($achX + 20) $by 290 52 10
        $g.DrawString($b.I, $fTitle, (Brush-Hex $cText), ($achX + 30), ($by + 10))
        $g.DrawString($b.T, $fSmallBold, (Brush-Hex $cText), ($achX + 70), ($by + 8))
        $g.DrawString($b.D, $fSmall, (Brush-Hex $cMuted), ($achX + 70), ($by + 28))
        $by += 58
    }
    
    $bmp.Save("screenshots/simulado-estatisticas.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
    Write-Host "Created simulado-estatisticas.png"
}

# -------------------------------------------------------------
# 8. SCREENSHOT: simulado-configuracoes.png (960x600)
# -------------------------------------------------------------
function Generate-Configuracoes {
    $res = Setup-Canvas 960 600
    $bmp = $res[0]; $g = $res[1]
    Draw-WindowControls $g 960
    
    $g.DrawString("Configurações & Preferências", $fTitle, (Brush-Hex $cText), 24, 20)
    $g.DrawLine((Pen-Hex $cBorderSoft 1), 0, 56, 960, 56)
    
    $cfgY = 80
    
    # Section 1: Tema e Visual
    Fill-RoundedRectangle $g (Brush-Hex $cSurface) 24 $cfgY 912 140 16
    Draw-RoundedRectangle $g (Pen-Hex $cBorder 1) 24 $cfgY 912 140 16
    
    $g.DrawString("🎨 Aparência & Temas", $fBodyBold, (Brush-Hex $cText), 44, ($cfgY + 18))
    $g.DrawString("Escolha a paleta de cores para o seu dispositivo", $fSmall, (Brush-Hex $cMuted), 44, ($cfgY + 40))
    
    # 3 Theme options
    $themes = @(
        @{ T = "☀ Modo Claro"; S = $false },
        @{ T = "🌙 Modo Escuro"; S = $true },
        @{ T = "⬛ Preto OLED"; S = $false }
    )
    $tx = 44
    foreach ($th in $themes) {
        $bg = if ($th.S) { "#1E2945" } else { $cContainerLow }
        $bc = if ($th.S) { $cPrimary } else { $cBorderSoft }
        Fill-RoundedRectangle $g (Brush-Hex $bg) $tx ($cfgY + 68) 180 50 10
        Draw-RoundedRectangle $g (Pen-Hex $bc 1.2) $tx ($cfgY + 68) 180 50 10
        $g.DrawString($th.T, $fSmallBold, (Brush-Hex $cText), ($tx + 35), ($cfgY + 84))
        if ($th.S) {
            $g.DrawString("✓", $fSmallBold, (Brush-Hex $cPrimaryLight), ($tx + 155), ($cfgY + 84))
        }
        $tx += 195
    }
    
    # Section 2: IA Local
    $iaY = $cfgY + 160
    Fill-RoundedRectangle $g (Brush-Hex $cSurface) 24 $iaY 912 150 16
    Draw-RoundedRectangle $g (Pen-Hex $cBorder 1) 24 $iaY 912 150 16
    
    $g.DrawString("🤖 Motor de IA Local (LiteRT-LM / Gemma 4)", $fBodyBold, (Brush-Hex $cText), 44, ($iaY + 18))
    $g.DrawString("Inferência 100% offline no hardware do aparelho • Zero envio para servidores externos", $fSmall, (Brush-Hex $cMuted), 44, ($iaY + 40))
    
    # Status Row
    Fill-RoundedRectangle $g (Brush-Hex $cContainerLow) 44 ($iaY + 70) 870 56 10
    Draw-RoundedRectangle $g (Pen-Hex $cBorderSoft 1) 44 ($iaY + 70) 870 56 10
    
    $g.DrawString("Modelo Instalado: Gemma-4-E2B-it.litertlm (GPU DirectML / Metal Ativo)", $fSmallBold, (Brush-Hex $cText), 64, ($iaY + 82))
    $g.DrawString("Consumo de memória: 1.8 GB RAM • Latência média: 24 tokens/segundo", $fSmall, (Brush-Hex $cDim), 64, ($iaY + 102))
    
    Fill-RoundedRectangle $g (Brush-Hex "#0E2A1E") 750 ($iaY + 82) 140 32 8
    $g.DrawString("● Motor Pronto", $fSmallBold, (Brush-Hex $cGreen), 770, ($iaY + 90))
    
    # Section 3: Sincronização Local (P2P LAN)
    $syncY = $iaY + 170
    Fill-RoundedRectangle $g (Brush-Hex $cSurface) 24 $syncY 912 140 16
    Draw-RoundedRectangle $g (Pen-Hex $cBorder 1) 24 $syncY 912 140 16
    
    $g.DrawString("📡 Sincronização P2P na Rede Local (Wi-Fi / LAN)", $fBodyBold, (Brush-Hex $cText), 44, ($syncY + 18))
    $g.DrawString("Transfira seu progresso, trilhas e flashcards para celular, tablet ou outro PC sem nuvem", $fSmall, (Brush-Hex $cMuted), 44, ($syncY + 40))
    
    Fill-RoundedRectangle $g (Brush-Hex $cContainerLow) 44 ($syncY + 68) 870 52 10
    Draw-RoundedRectangle $g (Pen-Hex $cBorderSoft 1) 44 ($syncY + 68) 870 52 10
    $g.DrawString("Dispositivo Principal • IP: 192.168.1.105:45831 • Código: 842-190", $fSmallBold, (Brush-Hex $cText), 64, ($syncY + 86))
    
    Fill-RoundedRectangle $g (Brush-Hex $cPrimary) 740 ($syncY + 76) 155 36 8
    $g.DrawString("Sincronizar Agora ⟳", $fSmallBold, (Brush-Hex "#FFFFFF"), 755, ($syncY + 86))
    
    $bmp.Save("screenshots/simulado-configuracoes.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
    Write-Host "Created simulado-configuracoes.png"
}

# Run All
Generate-HomeDesktop
Generate-Exercicios
Generate-Flashcards
Generate-TutorIA
Generate-Pomodoro
Generate-Biblioteca
Generate-Estatisticas
Generate-Configuracoes
Write-Host "ALL SCREENSHOTS GENERATED SUCCESSFULLY!"
