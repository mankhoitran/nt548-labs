param(
    [string]$TenStackHaTang = "nt548-lab02-cfn",
    [string]$TenStackPipeline = "nt548-lab02-pipeline",
    [string]$Region = "us-east-1",
    [switch]$XoaRepo
)

function XoaStack([string]$ten) {
    aws cloudformation describe-stacks --stack-name $ten --region $Region --query "Stacks[0].StackName" --output text 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Khong co stack $ten, bo qua."
        return
    }
    Write-Host "Dang xoa stack $ten ..."
    aws cloudformation delete-stack --stack-name $ten --region $Region
    aws cloudformation wait stack-delete-complete --stack-name $ten --region $Region
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Da xoa stack $ten." -ForegroundColor Green
    } else {
        Write-Host "Xoa stack $ten chua xong. Xem tab Events tren console CloudFormation." -ForegroundColor Red
    }
}

function LamRongBucket([string]$bucket) {
    if (-not $bucket -or $bucket -eq "None") { return }
    Write-Host "Lam rong bucket $bucket (ca cac phien ban cu)..."
    $tepTam = Join-Path $env:TEMP "xoa_phien_ban.json"
    while ($true) {
        $json = aws s3api list-object-versions --bucket $bucket --region $Region --max-items 500 `
            --query "{Objects: [Versions, DeleteMarkers][][].{Key: Key, VersionId: VersionId}}" --output json
        $ds = $json | Out-String | ConvertFrom-Json
        if (-not $ds.Objects -or $ds.Objects.Count -eq 0) { break }
        @{ Objects = @($ds.Objects); Quiet = $true } | ConvertTo-Json -Depth 4 | Set-Content $tepTam -Encoding ascii
        aws s3api delete-objects --bucket $bucket --region $Region --delete "file://$tepTam" | Out-Null
    }
    Remove-Item $tepTam -ErrorAction SilentlyContinue
}

XoaStack $TenStackHaTang

$bucket = aws cloudformation describe-stacks --stack-name $TenStackPipeline --region $Region `
    --query "Stacks[0].Outputs[?OutputKey=='BucketArtifact'].OutputValue" --output text 2>$null
if ($LASTEXITCODE -eq 0) {
    LamRongBucket $bucket
}
XoaStack $TenStackPipeline

$bucketTaskcat = aws s3api list-buckets --query "Buckets[?starts_with(Name, 'tcat-nt548-lab02-cfn')].Name" --output text
foreach ($b in ($bucketTaskcat -split "\s+" | Where-Object { $_ })) {
    Write-Host "Xoa bucket taskcat $b ..."
    LamRongBucket $b
    aws s3 rb "s3://$b" --force --region $Region | Out-Null
}

if ($XoaRepo) {
    Write-Host "Xoa repo CodeCommit nt548-lab02 ..."
    aws codecommit delete-repository --repository-name nt548-lab02 --region $Region | Out-Null
} else {
    Write-Host "Giu lai repo CodeCommit (them -XoaRepo neu muon xoa)."
}
