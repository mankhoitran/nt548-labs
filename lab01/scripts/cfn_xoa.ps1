param(
    [string]$TenStack = "nt548-lab01-cfn",
    [string]$Region = "us-east-1"
)

Write-Host "Dang xoa stack $TenStack (NAT Gateway mat khoang 1-2 phut)..."
aws cloudformation delete-stack --stack-name $TenStack --region $Region
aws cloudformation wait stack-delete-complete --stack-name $TenStack --region $Region
if ($LASTEXITCODE -eq 0) {
    Write-Host "Da xoa xong stack $TenStack." -ForegroundColor Green
} else {
    Write-Host "Chua xoa xong hoac bi loi. Xem tab Events cua stack tren console CloudFormation." -ForegroundColor Red
    exit 1
}
