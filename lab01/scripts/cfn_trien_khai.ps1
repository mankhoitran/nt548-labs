param(
    [string]$TenStack = "nt548-lab01-cfn",
    [string]$Region = "us-east-1",
    [string]$KhoaDefaultSg = "true"
)

$goc = Split-Path -Parent $PSScriptRoot

$taiKhoan = aws sts get-caller-identity --query Account --output text
if ($LASTEXITCODE -ne 0) {
    Write-Host "Khoa AWS het han hoac chua cau hinh. Cap nhat lai file ~/.aws/credentials." -ForegroundColor Red
    exit 1
}

$bucket = "nt548-cfn-$taiKhoan-$Region"
aws s3api head-bucket --bucket $bucket 2>$null
if ($LASTEXITCODE -ne 0) {
    Write-Host "Tao S3 bucket $bucket de chua cac template con..."
    aws s3 mb "s3://$bucket" --region $Region
    if ($LASTEXITCODE -ne 0) { exit 1 }
}

$ip = (curl.exe -s https://checkip.amazonaws.com).Trim()
Write-Host "IP duoc phep SSH vao bastion: $ip/32"

$thuMucBuild = Join-Path $goc "build"
New-Item -ItemType Directory -Force $thuMucBuild | Out-Null
$templateDaDongGoi = Join-Path $thuMucBuild "main.packaged.yaml"

Write-Host "Dong goi: tai 5 template con len S3..."
aws cloudformation package `
    --template-file (Join-Path $goc "cloudformation\main.yaml") `
    --s3-bucket $bucket `
    --output-template-file $templateDaDongGoi `
    --region $Region
if ($LASTEXITCODE -ne 0) { exit 1 }

Write-Host "Trien khai stack $TenStack (mat khoang 5-7 phut)..."
aws cloudformation deploy `
    --template-file $templateDaDongGoi `
    --stack-name $TenStack `
    --parameter-overrides "MyIpCidr=$ip/32" "KhoaDefaultSg=$KhoaDefaultSg" `
    --capabilities CAPABILITY_IAM CAPABILITY_AUTO_EXPAND `
    --region $Region
if ($LASTEXITCODE -ne 0) {
    Write-Host "Trien khai that bai. Cac buoc bi loi:" -ForegroundColor Red
    aws cloudformation describe-stack-events --stack-name $TenStack --region $Region `
        --query "StackEvents[?contains(ResourceStatus,'FAILED')].[LogicalResourceId,ResourceStatusReason]" --output table
    exit 1
}

aws cloudformation describe-stacks --stack-name $TenStack --region $Region `
    --query "Stacks[0].Outputs[].[OutputKey,OutputValue]" --output table
