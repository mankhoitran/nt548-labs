param(
    [string]$TenRepo = "nt548-lab02",
    [string]$Region = "us-east-1",
    [string]$Nhanh = "main"
)

$repoGoc = (git -C $PSScriptRoot rev-parse --show-toplevel).Trim()
$url = "https://git-codecommit.$Region.amazonaws.com/v1/repos/$TenRepo"

aws sts get-caller-identity --query Arn --output text | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Host "Khoa AWS het han hoac chua cau hinh. Cap nhat lai file ~/.aws/credentials." -ForegroundColor Red
    exit 1
}

Write-Host "Day nhanh $Nhanh len $url ..."
git -C $repoGoc -c credential.helper= -c 'credential.helper=!aws codecommit credential-helper $@' -c credential.UseHttpPath=true push $url "${Nhanh}:${Nhanh}"
if ($LASTEXITCODE -ne 0) {
    Write-Host "Push that bai. Kiem tra repo $TenRepo da duoc tao (chay tao_pipeline.ps1 truoc) va khoa AWS con han." -ForegroundColor Red
    exit 1
}

Write-Host "Da day ma nguon len CodeCommit. Pipeline se tu chay (neu bat TuDongKichHoat)." -ForegroundColor Green
Write-Host "Theo doi: aws codepipeline get-pipeline-state --name nt548-lab02-pipeline --query 'stageStates[].[stageName,latestExecution.status]' --output table"
