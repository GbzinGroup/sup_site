# ============================================================
#  Publicar o site da Supremacia no GitHub Pages
#  Repositorio: GbzinGroup/supremacia
#
#  COMO USAR NO VS CODE:
#   1. Extraia o ZIP do site (supremacia-updates-site.zip)
#      numa pasta qualquer.
#   2. Abra essa pasta no VS Code e abra o terminal
#      (Terminal > New Terminal). Ele ja e PowerShell.
#   3. Rode:
#      powershell -ExecutionPolicy Bypass -File .\publicar-supremacia.ps1
#
#  Na primeira vez o GitHub vai pedir login: entre com sua
#  conta do GitHub na janela que abrir. Se pedir senha e a
#  sua senha nao funcionar, use um Personal Access Token
#  (GitHub > Settings > Developer settings > Tokens).
#
#  AVISO (conferido em 2026-12-11): hoje o repositorio
#  GbzinGroup/supremacia NAO contem o site - ele contem uma
#  copia antiga do Relay PixGG, e o update.json no ar da
#  404. Por isso este script pergunta antes de substituir
#  o conteudo do repositorio pelo site. O relay de verdade
#  fica no repositorio GbzinGroup/naomi-relay-pixgg e no
#  Render, entao substituir aqui nao derruba o relay.
# ============================================================

$ErrorActionPreference = "Stop"

$RepoUrl = "https://github.com/GbzinGroup/supremacia.git"
$Branch  = "main"

Write-Host ""
Write-Host "=== Supremacia - Publicar no GitHub Pages ===" -ForegroundColor Cyan
Write-Host ""

# 1. Verificar se o git esta instalado
try {
    $gitVersion = git --version
} catch {
    Write-Host "ERRO: git nao encontrado. Instale o Git em https://git-scm.com/download/win e tente de novo." -ForegroundColor Red
    Read-Host "Aperte Enter para sair"
    exit 1
}
Write-Host "Git OK: $gitVersion"

# 2. Entrar na pasta do site, se o script estiver um nivel acima
if (-not (Test-Path "index.html") -and (Test-Path "supremacia-updates-site\index.html")) {
    Set-Location "supremacia-updates-site"
    Write-Host "Entrando na pasta supremacia-updates-site..."
}

# 3. Ler a versao e a APK do update.json (sem versao fixa no script)
if (-not (Test-Path "update.json")) {
    Write-Host "ERRO: update.json nao encontrado. Rode dentro da pasta extraida do ZIP." -ForegroundColor Red
    Read-Host "Aperte Enter para sair"
    exit 1
}
$manifesto = Get-Content "update.json" -Raw | ConvertFrom-Json
$versao = $manifesto.latestVersion
$apkVersionada = $manifesto.apkFile
if (-not $versao -or -not $apkVersionada) {
    Write-Host "ERRO: update.json sem latestVersion ou apkFile." -ForegroundColor Red
    Read-Host "Aperte Enter para sair"
    exit 1
}
Write-Host "Versao do site: $versao (APK: $apkVersionada)"

# 4. Verificar os arquivos do site
$necessarios = @("index.html", "update.json", "supremacia.apk", $apkVersionada, "supremacia-logo.jpg", ".nojekyll", ".well-known\assetlinks.json")
foreach ($f in $necessarios) {
    if (-not (Test-Path $f)) {
        Write-Host "ERRO: arquivo nao encontrado: $f" -ForegroundColor Red
        Write-Host "Rode este script dentro da pasta extraida do ZIP, junto com o index.html." -ForegroundColor Yellow
        Read-Host "Aperte Enter para sair"
        exit 1
    }
}
Write-Host "Arquivos do site OK."

# 5. Iniciar o repositorio (se ainda nao for um)
if (-not (Test-Path ".git")) {
    git init -b $Branch
    git remote add origin $RepoUrl
    Write-Host "Repositorio iniciado e ligado ao GitHub."
} else {
    $remoto = git remote get-url origin 2>$null
    if (-not $remoto) {
        git remote add origin $RepoUrl
    } elseif ($remoto -ne $RepoUrl) {
        git remote set-url origin $RepoUrl
    }
    git branch -M $Branch
    Write-Host "Repositorio ja existia, conferido."
}

# Identidade local so se o git ainda nao tiver uma configurada
$nomeGit = git config user.name 2>$null
if (-not $nomeGit) { git config user.name "GbzinGroup" }
$emailGit = git config user.email 2>$null
if (-not $emailGit) { git config user.email "gbzin@users.noreply.github.com" }

# 6. Commit
git add -A
$status = git status --porcelain
if ($status) {
    git commit -m "Site Supremacia v$versao - atualizacoes e download da APK"
    Write-Host "Commit criado."
} else {
    Write-Host "Nada novo para commitar."
}

# 7. Conferir o que ja existe no GitHub antes de enviar
Write-Host "Conferindo o repositorio no GitHub (pode abrir a janela de login)..."
git fetch origin $Branch 2>$null
$temRemoto = $false
git rev-parse --verify "origin/$Branch" >$null 2>$null
if ($LASTEXITCODE -eq 0) { $temRemoto = $true }

$forcar = $false
if ($temRemoto) {
    git merge-base --is-ancestor "origin/$Branch" HEAD 2>$null
    if ($LASTEXITCODE -ne 0) {
        Write-Host ""
        Write-Host "ATENCAO: o repositorio GbzinGroup/supremacia ja tem outro conteudo" -ForegroundColor Yellow
        Write-Host "(em 2026-12-11 era uma copia antiga do Relay PixGG, sem o site e" -ForegroundColor Yellow
        Write-Host "sem update.json). Publicar vai SUBSTITUIR esse conteudo pelo site" -ForegroundColor Yellow
        Write-Host "da Supremacia v$versao. O relay de verdade (repositorio" -ForegroundColor Yellow
        Write-Host "naomi-relay-pixgg + Render) nao e afetado." -ForegroundColor Yellow
        Write-Host ""
        $resposta = Read-Host "Digite SIM para substituir e publicar, ou Enter para cancelar"
        if ($resposta -ne "SIM") {
            Write-Host "Cancelado. Nada foi enviado." -ForegroundColor Yellow
            Read-Host "Aperte Enter para sair"
            exit 0
        }
        $forcar = $true
    }
}

# 8. Push
Write-Host "Enviando para o GitHub..."
if ($forcar) {
    git push --force-with-lease -u origin $Branch
} else {
    git push -u origin $Branch
}
if ($LASTEXITCODE -ne 0) {
    Write-Host ""
    Write-Host "ERRO ao enviar. Verifique seu login do GitHub e tente de novo." -ForegroundColor Red
    Write-Host "Se a senha nao funcionar, crie um Token em GitHub > Settings > Developer settings > Personal access tokens e use ele como senha." -ForegroundColor Yellow
    Read-Host "Aperte Enter para sair"
    exit 1
}

# 9. Tentar ligar o GitHub Pages sozinho (so funciona com o GitHub CLI instalado)
if (Get-Command gh -ErrorAction SilentlyContinue) {
    try {
        gh api -X POST "repos/GbzinGroup/supremacia/pages" -f "source[branch]=main" -f "source[path]=/" | Out-Null
        Write-Host "GitHub Pages ativado automaticamente." -ForegroundColor Green
    } catch {
        Write-Host "Nao consegui ativar o Pages sozinho. Ative em Settings > Pages (passo abaixo)." -ForegroundColor Yellow
    }
}

Write-Host ""
Write-Host "PRONTO! Site v$versao enviado para o GitHub." -ForegroundColor Green
Write-Host ""
Write-Host "Se o Pages ainda nao estiver ligado, ative (so 1 vez):"
Write-Host "  github.com/GbzinGroup/supremacia > Settings > Pages"
Write-Host "  Branch: main | Pasta: / (root) > Save"
Write-Host ""
Write-Host "Depois confira se esta no ar (pode demorar 1-2 min):"
Write-Host "  https://gbzingroup.github.io/supremacia/update.json"
Write-Host "  https://gbzingroup.github.io/supremacia/"
Write-Host "  O update.json tem que mostrar latestVersion $versao."
Write-Host "  App Links: confira tambem https://gbzingroup.github.io/supremacia/.well-known/assetlinks.json"
Write-Host ""
Read-Host "Aperte Enter para fechar"
