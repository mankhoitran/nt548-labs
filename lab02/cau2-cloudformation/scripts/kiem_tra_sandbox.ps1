param(
    [string]$TenProfile = "sandbox",
    [string]$Vung = "us-east-1"
)

$ErrorActionPreference = "Continue"
$env:AWS_PROFILE = $TenProfile
$env:AWS_DEFAULT_REGION = $Vung
$tam = $env:TEMP
$hauTo = Get-Random -Minimum 10000 -Maximum 99999
$ketQua = [ordered]@{}

function ChayThuLai([scriptblock]$Lenh, [int]$SoLan = 6) {
    for ($lan = 1; $lan -le $SoLan; $lan++) {
        $dauRa = & $Lenh 2>&1
        if ($LASTEXITCODE -eq 0) { return $dauRa }
        if ($lan -lt $SoLan) {
            Write-Host "  Chua duoc (lan $lan), doi IAM cap nhat roi thu lai..." -ForegroundColor DarkGray
            Start-Sleep -Seconds 10
        }
    }
    $dauRa | ForEach-Object { Write-Host "  $_" -ForegroundColor Red }
    return $null
}

$taiKhoan = aws sts get-caller-identity --query Account --output text
if ($LASTEXITCODE -ne 0) {
    Write-Host "Khong dung duoc profile '$TenProfile'. Chay 'aws configure --profile $TenProfile' truoc." -ForegroundColor Red
    exit 1
}
$taiKhoan = $taiKhoan.Trim()
$nguoiGoi = (aws sts get-caller-identity --query Arn --output text).Trim()

Write-Host "NT548 Lab 2 - Cau 2: kiem tra sandbox cua giang vien" -ForegroundColor Cyan
Write-Host "Thoi diem : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "Tai khoan : $taiKhoan"
Write-Host "Dang dung : $nguoiGoi"
Write-Host "Region    : $Vung"

Write-Host ""
Write-Host "===== 1. Tao IAM role cho CodeBuild va CodePipeline =====" -ForegroundColor Cyan
$tenRole = "nt548-thu-role-$hauTo"
'{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":["codebuild.amazonaws.com","codepipeline.amazonaws.com"]},"Action":"sts:AssumeRole"}]}' | Set-Content "$tam\nt548_tin_cay.json" -Encoding ascii
$arnRole = aws iam create-role --role-name $tenRole --assume-role-policy-document "file://$tam\nt548_tin_cay.json" --query Role.Arn --output text
$coRole = $LASTEXITCODE -eq 0
if ($coRole) {
    $arnRole = $arnRole.Trim()
    Write-Host "  Tao duoc: $arnRole" -ForegroundColor Green
    $ketQua["Tao IAM role"] = "DUOC"
} else {
    $ketQua["Tao IAM role"] = "BI CHAN"
}

Write-Host ""
Write-Host "===== 2. Tao repo CodeCommit =====" -ForegroundColor Cyan
$tenRepo = "nt548-thu-$hauTo"
$urlRepo = aws codecommit create-repository --repository-name $tenRepo --query repositoryMetadata.cloneUrlHttp --output text
if ($LASTEXITCODE -eq 0) {
    Write-Host "  Tao duoc: $($urlRepo.Trim())" -ForegroundColor Green
    aws codecommit delete-repository --repository-name $tenRepo | Out-Null
    $ketQua["Tao repo CodeCommit"] = "DUOC"
} else {
    $ketQua["Tao repo CodeCommit"] = "BI CHAN"
}

Write-Host ""
Write-Host "===== 3. Tao project CodeBuild (BUILD_GENERAL1_SMALL) =====" -ForegroundColor Cyan
if ($coRole) {
    Start-Sleep -Seconds 10
    $tenProject = "nt548-thu-$hauTo"
    @"
{
  "name": "$tenProject",
  "source": {"type": "NO_SOURCE", "buildspec": "version: 0.2\nphases:\n  build:\n    commands:\n      - echo xin chao"},
  "artifacts": {"type": "NO_ARTIFACTS"},
  "environment": {"type": "LINUX_CONTAINER", "image": "aws/codebuild/standard:7.0", "computeType": "BUILD_GENERAL1_SMALL"},
  "serviceRole": "$arnRole"
}
"@ | Set-Content "$tam\nt548_codebuild.json" -Encoding ascii
    $arnProject = ChayThuLai { aws codebuild create-project --cli-input-json "file://$tam\nt548_codebuild.json" --query project.arn --output text }
    if ($arnProject) {
        Write-Host "  Tao duoc: $arnProject" -ForegroundColor Green
        aws codebuild delete-project --name $tenProject | Out-Null
        $ketQua["Tao project CodeBuild"] = "DUOC"
    } else {
        $ketQua["Tao project CodeBuild"] = "BI CHAN"
    }
} else {
    Write-Host "  Bo qua vi khong tao duoc role." -ForegroundColor Yellow
    $ketQua["Tao project CodeBuild"] = "KHONG THU DUOC"
}

Write-Host ""
Write-Host "===== 4. Tao CodePipeline =====" -ForegroundColor Cyan
if ($coRole) {
    $bucket = "nt548-thu-$taiKhoan-$hauTo"
    aws s3api create-bucket --bucket $bucket | Out-Null
    $coBucket = $LASTEXITCODE -eq 0
    @"
{
  "pipeline": {
    "name": "nt548-thu-$hauTo",
    "roleArn": "$arnRole",
    "artifactStore": {"type": "S3", "location": "$bucket"},
    "stages": [
      {"name": "Nguon", "actions": [{"name": "S3", "actionTypeId": {"category": "Source", "owner": "AWS", "provider": "S3", "version": "1"},
        "configuration": {"S3Bucket": "$bucket", "S3ObjectKey": "khong-ton-tai.zip", "PollForSourceChanges": "false"},
        "outputArtifacts": [{"name": "MaNguon"}]}]},
      {"name": "Duyet", "actions": [{"name": "DuyetTay", "actionTypeId": {"category": "Approval", "owner": "AWS", "provider": "Manual", "version": "1"}}]}
    ]
  }
}
"@ | Set-Content "$tam\nt548_pipeline.json" -Encoding ascii
    $tenPipeline = ChayThuLai { aws codepipeline create-pipeline --cli-input-json "file://$tam\nt548_pipeline.json" --query pipeline.name --output text }
    if ($tenPipeline) {
        Write-Host "  Tao duoc: $tenPipeline" -ForegroundColor Green
        aws codepipeline delete-pipeline --name "nt548-thu-$hauTo"
        $ketQua["Tao CodePipeline"] = "DUOC"
    } else {
        $ketQua["Tao CodePipeline"] = "BI CHAN"
    }
    if ($coBucket) { aws s3 rb "s3://$bucket" --force | Out-Null }
} else {
    Write-Host "  Bo qua vi khong tao duoc role." -ForegroundColor Yellow
    $ketQua["Tao CodePipeline"] = "KHONG THU DUOC"
}

if ($coRole) { aws iam delete-role --role-name $tenRole }
Remove-Item "$tam\nt548_tin_cay.json", "$tam\nt548_codebuild.json", "$tam\nt548_pipeline.json" -ErrorAction SilentlyContinue

Write-Host ""
Write-Host "===== TOM TAT (da xoa het tai nguyen thu) =====" -ForegroundColor Cyan
foreach ($muc in $ketQua.Keys) {
    $mau = if ($ketQua[$muc] -eq "DUOC") { "Green" } else { "Red" }
    Write-Host ("  {0,-28} {1}" -f $muc, $ketQua[$muc]) -ForegroundColor $mau
}
