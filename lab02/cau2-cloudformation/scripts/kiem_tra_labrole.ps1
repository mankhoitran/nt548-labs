param(
    [string]$TenRole = "LabRole"
)

$json = aws iam get-role --role-name $TenRole --query "Role.AssumeRolePolicyDocument.Statement[].Principal.Service" --output json
if ($LASTEXITCODE -ne 0) {
    Write-Host "Khong doc duoc role $TenRole. Khoa AWS con han khong?" -ForegroundColor Red
    exit 1
}

$dichVu = @()
foreach ($muc in ($json | Out-String | ConvertFrom-Json)) {
    $dichVu += $muc
}

$canCo = [ordered]@{
    "codebuild.amazonaws.com"      = "CodeBuild chay buildspec"
    "codepipeline.amazonaws.com"   = "CodePipeline dieu phoi cac buoc"
    "cloudformation.amazonaws.com" = "Buoc deploy CloudFormation trong pipeline"
    "events.amazonaws.com"         = "EventBridge tu chay pipeline khi co commit"
    "lambda.amazonaws.com"         = "Lambda khoa Default SG trong template"
}

$thieu = 0
Write-Host "Dich vu duoc phep dung $TenRole :"
foreach ($ten in $canCo.Keys) {
    if ($dichVu -contains $ten) {
        Write-Host ("  [CO]    {0,-30} {1}" -f $ten, $canCo[$ten]) -ForegroundColor Green
    } else {
        Write-Host ("  [KHONG] {0,-30} {1}" -f $ten, $canCo[$ten]) -ForegroundColor Red
        $thieu++
    }
}

if ($thieu -gt 0) {
    Write-Host "Co $thieu dich vu khong dung duoc $TenRole. Gui ket qua nay de dieu chinh pipeline." -ForegroundColor Yellow
    if (-not ($dichVu -contains "events.amazonaws.com")) {
        Write-Host "Neu chi thieu events.amazonaws.com: tao pipeline voi -TuDongKichHoat false va chay pipeline bang lenh start-pipeline-execution." -ForegroundColor Yellow
    }
}
