# ============================================================
#  Publicar o site da Supremacia no GitHub Pages
#  Repositorio: GbzinGroup/supremacia
#
#  COMO USAR NO VS CODE:
#   1. Extraia o ZIP do site (supremacia-updates-site.zip)
#      numa pasta qualquer.
#   2. Copie este arquivo (publicar-supremacia.ps1) para
#      DENTRO dessa pasta, junto com o index.html.
#   3. Abra essa pasta no VS Code e abra o terminal
#      (Terminal > New Terminal). Ele ja e PowerShell.
#   4. Rode:
#      powershell -ExecutionPolicy Bypass -File .\publicar-supremacia.ps1
#
#  Na primeira vez o GitHub vai pedir login: entre com sua
#  conta do GitHub na janela que abrir. Se pedir senha e a
#  sua senha nao funcionar, use um Personal Access Token
#  (GitHub > Settings > Developer settings > Tokens).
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

# 3. Verificar os arquivos do site
$necessarios = @("index.html", "update.json", "supremacia.apk", "supremacia-v5.3.0.apk", "supremacia-logo.jpg")
foreach ($f in $necessarios) {
    if (-not (Test-Path $f)) {
        Write-Host "ERRO: arquivo nao encontrado: $f" -ForegroundColor Red
        Write-Host "Rode este script dentro da pasta extraida do ZIP, junto com o index.html." -ForegroundColor Yellow
        Read-Host "Aperte Enter para sair"
        exit 1
    }
}
Write-Host "Arquivos do site OK."

# 4. Iniciar o repositorio (se ainda nao for um)
if (-not (Test-Path ".git")) {
    git init -b $Branch
    git remote add origin $RepoUrl
    Write-Host "Repositorio iniciado e ligado ao GitHub."
} else {
    $remoto = git remote get-url origin 2>$null
    if (-not $remoto) {
        git remote add origin $RepoUrl
    }
    git branch -M $Branch
    Write-Host "Repositorio ja existia, conferido."
}

# 5. Commit e push
git add -A
$status = git status --porcelain
if ($status) {
    git commit -m "Site Supremacia v5.3.0 - atualizacoes e download da APK"
    Write-Host "Commit criado."
} else {
    Write-Host "Nada novo para enviar (tudo ja estava no GitHub)."
}

Write-Host "Enviando para o GitHub (pode abrir a janela de login)..."
try {
    git push -u origin $Branch
} catch {
    Write-Host ""
    Write-Host "ERRO ao enviar. Verifique seu login do GitHub e tente de novo." -ForegroundColor Red
    Write-Host "Se a senha nao funcionar, crie um Token em GitHub > Settings > Developer settings > Personal access tokens e use ele como senha." -ForegroundColor Yellow
    Read-Host "Aperte Enter para sair"
    exit 1
}

# 6. Tentar ligar o GitHub Pages sozinho (so funciona com o GitHub CLI instalado)
if (Get-Command gh -ErrorAction SilentlyContinue) {
    try {
        gh api -X POST "repos/GbzinGroup/supremacia/pages" -f "source[branch]=main" -f "source[path]=/" | Out-Null
        Write-Host "GitHub Pages ativado automaticamente." -ForegroundColor Green
    } catch {
        Write-Host "Nao consegui ativar o Pages sozinho. Ative em Settings > Pages (passo abaixo)." -ForegroundColor Yellow
    }
}

Write-Host ""
Write-Host "PRONTO! Site enviado para o GitHub." -ForegroundColor Green
Write-Host ""
Write-Host "Se for a primeira vez, ative o Pages (so 1 vez):"
Write-Host "  github.com/GbzinGroup/supremacia > Settings > Pages"
Write-Host "  Branch: main | Pasta: / (root) > Save"
Write-Host ""
Write-Host "Depois confira se esta no ar (pode demorar 1-2 min):"
Write-Host "  https://gbzingroup.github.io/supremacia/update.json"
Write-Host "  https://gbzingroup.github.io/supremacia/"
Write-Host ""
Read-Host "Aperte Enter para fechar"
