param(
    [string]$TenStack = "nt548-lab02-pipeline",
    [string]$Region = "us-east-1",
    [string]$ChayTaskcat = "true",
    [string]$TuDongKichHoat = "true",
    [ValidateSet("CodeCommit", "S3")]
    [string]$LoaiNguon = "CodeCommit",
    [string]$TenKeyPair = "nt548-lab02"
)

$goc = Split-Path -Parent $PSScriptRoot

aws sts get-caller-identity --query Arn --output text | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Host "Khoa AWS het han hoac chua cau hinh. Cap nhat lai file ~/.aws/credentials." -ForegroundColor Red
    exit 1
}

aws ec2 describe-key-pairs --key-names $TenKeyPair --region $Region --query "KeyPairs[0].KeyName" --output text 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) {
    $tepKhoa = Join-Path $HOME ".ssh\$TenKeyPair.pem"
    New-Item -ItemType Directory -Force (Split-Path $tepKhoa) | Out-Null
    $noiDungKhoa = aws ec2 create-key-pair --key-name $TenKeyPair --key-type rsa --region $Region --query KeyMaterial --output text
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Khong tao duoc key pair $TenKeyPair." -ForegroundColor Red
        exit 1
    }
    Remove-Item $tepKhoa -Force -ErrorAction SilentlyContinue
    [IO.File]::WriteAllText($tepKhoa, (($noiDungKhoa -join "`n") + "`n"))
    icacls $tepKhoa /inheritance:r /grant:r "$($env:USERNAME):(R)" | Out-Null
    Write-Host "Da tao key pair $TenKeyPair, khoa SSH luu tai $tepKhoa" -ForegroundColor Green
} else {
    Write-Host "Dung key pair co san: $TenKeyPair"
}

$ip = (curl.exe -s https://checkip.amazonaws.com).Trim()
Write-Host "IP duoc phep SSH vao bastion: $ip/32"

Write-Host "Tao/cap nhat stack $TenStack (nguon $LoaiNguon, IAM role, S3, CodeBuild, CodePipeline, EventBridge)..."
aws cloudformation deploy `
    --template-file (Join-Path $goc "pipeline\pipeline.yaml") `
    --stack-name $TenStack `
    --parameter-overrides "MyIpCidr=$ip/32" "ChayTaskcat=$ChayTaskcat" "TuDongKichHoat=$TuDongKichHoat" "LoaiNguon=$LoaiNguon" "TenKeyPair=$TenKeyPair" `
    --capabilities CAPABILITY_IAM `
    --region $Region
if ($LASTEXITCODE -ne 0) {
    Write-Host "Tao pipeline that bai. Cac buoc bi loi:" -ForegroundColor Red
    aws cloudformation describe-stack-events --stack-name $TenStack --region $Region `
        --query "StackEvents[?contains(ResourceStatus,'FAILED')].[LogicalResourceId,ResourceStatusReason]" --output table
    exit 1
}

aws cloudformation describe-stacks --stack-name $TenStack --region $Region `
    --query "Stacks[0].Outputs[].[OutputKey,OutputValue]" --output table
if ($LoaiNguon -eq "S3") {
    Write-Host "Buoc tiep theo: chay scripts\day_code_len_s3.ps1 de day ma nguon len S3 va kich hoat pipeline." -ForegroundColor Green
} else {
    Write-Host "Buoc tiep theo: chay scripts\day_code_len_codecommit.ps1 de day ma nguon len CodeCommit va kich hoat pipeline." -ForegroundColor Green
}
