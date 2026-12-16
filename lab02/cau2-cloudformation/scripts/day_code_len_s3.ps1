param(
    [string]$TenStack = "nt548-lab02-pipeline",
    [string]$Region = "us-east-1"
)

$repoGoc = (git -C $PSScriptRoot rev-parse --show-toplevel).Trim()

aws sts get-caller-identity --query Arn --output text | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Host "Khoa AWS het han hoac chua cau hinh." -ForegroundColor Red
    exit 1
}

$bucket = aws cloudformation describe-stacks --stack-name $TenStack --region $Region `
    --query "Stacks[0].Outputs[?OutputKey=='BucketArtifact'].OutputValue" --output text
$khoaS3 = aws cloudformation describe-stacks --stack-name $TenStack --region $Region `
    --query "Stacks[0].Outputs[?OutputKey=='KhoaNguonS3'].OutputValue" --output text
if ($LASTEXITCODE -ne 0 -or -not $khoaS3 -or $khoaS3 -eq "None") {
    Write-Host "Stack $TenStack chua co hoac khong dung nguon S3. Chay tao_pipeline.ps1 -LoaiNguon S3 truoc." -ForegroundColor Red
    exit 1
}

$chuaCommit = git -C $repoGoc status --porcelain
if ($chuaCommit) {
    Write-Host "Luu y: co thay doi chua commit, file zip chi lay noi dung da commit (HEAD)." -ForegroundColor Yellow
}

$commit = (git -C $repoGoc log -1 --format="%h %s").Trim()
$tepZip = Join-Path $env:TEMP "nt548-lab02-nguon.zip"
Remove-Item $tepZip -ErrorAction SilentlyContinue
git -C $repoGoc archive --format=zip -o $tepZip HEAD
if ($LASTEXITCODE -ne 0) {
    Write-Host "Khong tao duoc file zip tu git." -ForegroundColor Red
    exit 1
}

Write-Host "Day commit $commit len s3://$bucket/$khoaS3 ..."
aws s3 cp $tepZip "s3://$bucket/$khoaS3" --region $Region --metadata "commit=$($commit.Split(' ')[0])"
if ($LASTEXITCODE -ne 0) {
    Write-Host "Upload that bai." -ForegroundColor Red
    exit 1
}
Remove-Item $tepZip -ErrorAction SilentlyContinue

Write-Host "Da day ma nguon len S3. Pipeline se tu chay (neu bat TuDongKichHoat)." -ForegroundColor Green
Write-Host "Theo doi: aws codepipeline get-pipeline-state --name $TenStack --query 'stageStates[].[stageName,latestExecution.status]' --output table"
