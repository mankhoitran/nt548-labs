param(
    [string]$Repo = "MINHMHNIM/nt548-lab02",
    [string]$TenProfile = "default",
    [switch]$KhongCapNhatIp
)

if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
    Write-Host "Chua cai GitHub CLI. Cai bang lenh: winget install --id GitHub.cli" -ForegroundColor Red
    Write-Host "Cai xong mo PowerShell moi, chay: gh auth login" -ForegroundColor Red
    exit 1
}

gh auth status 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Host "GitHub CLI chua dang nhap. Chay: gh auth login" -ForegroundColor Red
    exit 1
}

$tepKhoa = Join-Path $HOME ".aws\credentials"
if (-not (Test-Path $tepKhoa)) {
    Write-Host "Khong thay $tepKhoa. Copy khoi AWS CLI trong AWS Details cua Learner Lab vao file nay truoc." -ForegroundColor Red
    exit 1
}

$khoa = @{}
$dangDoc = $false
foreach ($dong in Get-Content $tepKhoa) {
    if ($dong -match '^\s*\[(.+)\]\s*$') {
        $dangDoc = ($Matches[1].Trim() -eq $TenProfile)
        continue
    }
    if ($dangDoc -and $dong -match '^\s*([A-Za-z_]+)\s*=\s*(.+?)\s*$') {
        $khoa[$Matches[1].ToLower()] = $Matches[2]
    }
}

$canCo = @("aws_access_key_id", "aws_secret_access_key", "aws_session_token")
foreach ($ten in $canCo) {
    if (-not $khoa.ContainsKey($ten)) {
        Write-Host "Profile [$TenProfile] thieu $ten. Kiem tra lai file credentials." -ForegroundColor Red
        exit 1
    }
}

aws sts get-caller-identity --profile $TenProfile --query Arn --output text | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Host "Khoa trong file credentials da het han. Bam Start Lab va copy lai khoi AWS CLI." -ForegroundColor Red
    exit 1
}

gh secret set AWS_ACCESS_KEY_ID --repo $Repo --body $khoa["aws_access_key_id"]
gh secret set AWS_SECRET_ACCESS_KEY --repo $Repo --body $khoa["aws_secret_access_key"]
gh secret set AWS_SESSION_TOKEN --repo $Repo --body $khoa["aws_session_token"]

if (-not $KhongCapNhatIp) {
    $ip = (curl.exe -s https://checkip.amazonaws.com).Trim()
    gh secret set MY_IP_CIDR --repo $Repo --body "$ip/32"
    Write-Host "Da cap nhat MY_IP_CIDR theo IP hien tai."
}

Write-Host "Da cap nhat khoa AWS vao GitHub Secrets cua $Repo." -ForegroundColor Green
Write-Host "Khoa nay het han khi phien Learner Lab ket thuc; lan Start Lab sau nho chay lai script."
