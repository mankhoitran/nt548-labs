$ErrorActionPreference = "Continue"
$tam = $env:TEMP
$taiKhoan = (aws sts get-caller-identity --query Account --output text).Trim()
$nguoiGoi = (aws sts get-caller-identity --query Arn --output text).Trim()
$vaiTro = "arn:aws:iam::${taiKhoan}:role/LabRole"
$bucket = "nt548-cfn-$taiKhoan-us-east-1"
$ketQua = [ordered]@{}

Write-Host "NT548 Lab 2 - Cau 2: kiem tra CodeBuild / CodePipeline tren AWS Academy Learner Lab" -ForegroundColor Cyan
Write-Host "Thoi diem : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "Tai khoan : $taiKhoan"
Write-Host "Dang dung : $nguoiGoi"

Write-Host ""
Write-Host "===== 1. Trust policy cua LabRole co cho CodeBuild, CodePipeline dung khong =====" -ForegroundColor Cyan
$dsDichVu = (aws iam get-role --role-name LabRole --query "Role.AssumeRolePolicyDocument.Statement[].Principal.Service[]" --output text) -split "\s+" | Where-Object { $_ }
Write-Host "LabRole tin cay $($dsDichVu.Count) dich vu."
foreach ($dv in "cloudformation.amazonaws.com", "codebuild.amazonaws.com", "codepipeline.amazonaws.com") {
    if ($dsDichVu -contains $dv) {
        Write-Host ("  {0,-32} CO" -f $dv) -ForegroundColor Green
    } else {
        Write-Host ("  {0,-32} KHONG" -f $dv) -ForegroundColor Red
    }
}
$ketQua["LabRole tin cay codebuild/codepipeline"] = if (($dsDichVu -contains "codebuild.amazonaws.com") -and ($dsDichVu -contains "codepipeline.amazonaws.com")) { "CO" } else { "KHONG" }

Write-Host ""
Write-Host "===== 2. Thu tao IAM role rieng cho CodeBuild =====" -ForegroundColor Cyan
'{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"codebuild.amazonaws.com"},"Action":"sts:AssumeRole"}]}' | Set-Content "$tam\thu_tin_cay.json" -Encoding ascii
aws iam create-role --role-name nt548-thu-codebuild-role --assume-role-policy-document "file://$tam\thu_tin_cay.json" --query Role.Arn --output text
if ($LASTEXITCODE -eq 0) {
    aws iam delete-role --role-name nt548-thu-codebuild-role
    Write-Host "Tao duoc role (da xoa lai)." -ForegroundColor Yellow
    $ketQua["Tao IAM role moi"] = "DUOC"
} else {
    $ketQua["Tao IAM role moi"] = "BI CHAN"
}

Write-Host ""
Write-Host "===== 3. Thu tao project CodeBuild voi LabRole =====" -ForegroundColor Cyan
@"
{
  "name": "nt548-thu-codebuild",
  "source": {"type": "NO_SOURCE", "buildspec": "version: 0.2\nphases:\n  build:\n    commands:\n      - echo xin chao"},
  "artifacts": {"type": "NO_ARTIFACTS"},
  "environment": {"type": "LINUX_CONTAINER", "image": "aws/codebuild/standard:7.0", "computeType": "BUILD_GENERAL1_SMALL"},
  "serviceRole": "$vaiTro"
}
"@ | Set-Content "$tam\thu_codebuild.json" -Encoding ascii
aws codebuild create-project --cli-input-json "file://$tam\thu_codebuild.json" --query project.arn --output text
if ($LASTEXITCODE -eq 0) {
    aws codebuild delete-project --name nt548-thu-codebuild | Out-Null
    Write-Host "Tao duoc project (da xoa lai)." -ForegroundColor Yellow
    $ketQua["Tao project CodeBuild"] = "DUOC"
} else {
    $ketQua["Tao project CodeBuild"] = "BI CHAN"
}

Write-Host ""
Write-Host "===== 4. Thu tao CodePipeline voi LabRole =====" -ForegroundColor Cyan
@"
{
  "pipeline": {
    "name": "nt548-thu-pipeline",
    "roleArn": "$vaiTro",
    "artifactStore": {"type": "S3", "location": "$bucket"},
    "stages": [
      {"name": "Nguon", "actions": [{"name": "S3", "actionTypeId": {"category": "Source", "owner": "AWS", "provider": "S3", "version": "1"},
        "configuration": {"S3Bucket": "$bucket", "S3ObjectKey": "khong-ton-tai.zip", "PollForSourceChanges": "false"},
        "outputArtifacts": [{"name": "MaNguon"}]}]},
      {"name": "Duyet", "actions": [{"name": "DuyetTay", "actionTypeId": {"category": "Approval", "owner": "AWS", "provider": "Manual", "version": "1"}}]}
    ]
  }
}
"@ | Set-Content "$tam\thu_pipeline.json" -Encoding ascii
aws codepipeline create-pipeline --cli-input-json "file://$tam\thu_pipeline.json" --query pipeline.name --output text
if ($LASTEXITCODE -eq 0) {
    aws codepipeline delete-pipeline --name nt548-thu-pipeline
    Write-Host "Tao duoc pipeline (da xoa lai)." -ForegroundColor Yellow
    $ketQua["Tao CodePipeline"] = "DUOC"
} else {
    $ketQua["Tao CodePipeline"] = "BI CHAN"
}

Remove-Item "$tam\thu_tin_cay.json", "$tam\thu_codebuild.json", "$tam\thu_pipeline.json" -ErrorAction SilentlyContinue

Write-Host ""
Write-Host "===== TOM TAT =====" -ForegroundColor Cyan
foreach ($muc in $ketQua.Keys) {
    $mau = if ($ketQua[$muc] -in "DUOC", "CO") { "Green" } else { "Red" }
    Write-Host ("  {0,-42} {1}" -f $muc, $ketQua[$muc]) -ForegroundColor $mau
}
