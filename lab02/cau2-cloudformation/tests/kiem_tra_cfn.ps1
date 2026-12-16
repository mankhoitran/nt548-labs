param(
    [string]$TenStack = "nt548-lab02-cfn",
    [string]$Region = "us-east-1",
    [string]$KhoaSsh = (Join-Path $HOME ".ssh\labsuser.pem")
)

$script:dat = 0
$script:truot = 0

function KiemTra([string]$ma, [string]$moTa, [bool]$ketQua) {
    if ($ketQua) {
        Write-Host "[PASS] $ma $moTa" -ForegroundColor Green
        $script:dat++
    } else {
        Write-Host "[FAIL] $ma $moTa" -ForegroundColor Red
        $script:truot++
    }
}

function DocJson([string[]]$dong) {
    return (($dong -join "`n") | ConvertFrom-Json)
}

function SoPhanTu($danhSach) {
    return ($danhSach | Measure-Object).Count
}

$dongOutput = aws cloudformation describe-stacks --stack-name $TenStack --region $Region --query "Stacks[0].Outputs" --output json
if ($LASTEXITCODE -ne 0) {
    Write-Host "Khong doc duoc stack $TenStack. Stack da trien khai chua, khoa AWS con han khong?" -ForegroundColor Red
    exit 1
}
$ra = @{}
DocJson $dongOutput | ForEach-Object { $ra[$_.OutputKey] = $_.OutputValue }

Write-Host "Kiem tra stack $TenStack ($Region)"
Write-Host ""

$cidr = aws ec2 describe-vpcs --vpc-ids $ra.VpcId --region $Region --query "Vpcs[0].CidrBlock" --output text
$dns = aws ec2 describe-vpc-attribute --vpc-id $ra.VpcId --attribute enableDnsHostnames --region $Region --query "EnableDnsHostnames.Value" --output text
KiemTra "TC01" "VPC co CIDR 10.0.0.0/16 va bat DNS hostnames" ($cidr -eq "10.0.0.0/16" -and $dns -eq "True")

$pubMap = aws ec2 describe-subnets --subnet-ids $ra.PublicSubnetId --region $Region --query "Subnets[0].MapPublicIpOnLaunch" --output text
KiemTra "TC02" "Public subnet tu gan IP public" ($pubMap -eq "True")

$priMap = aws ec2 describe-subnets --subnet-ids $ra.PrivateSubnetId --region $Region --query "Subnets[0].MapPublicIpOnLaunch" --output text
KiemTra "TC03" "Private subnet khong tu gan IP public" ($priMap -eq "False")

$igw = aws ec2 describe-internet-gateways --internet-gateway-ids $ra.InternetGatewayId --region $Region --query "InternetGateways[0].Attachments[0].[VpcId,State]" --output text
KiemTra "TC04" "Internet Gateway gan vao VPC" (($igw -join " ") -match [regex]::Escape($ra.VpcId) -and ($igw -join " ") -match "available")

$nat = (DocJson (aws ec2 describe-nat-gateways --nat-gateway-ids $ra.NatGatewayId --region $Region --output json)).NatGateways[0]
KiemTra "TC05" "NAT Gateway available, nam trong public subnet, co Elastic IP $($ra.NatPublicIp)" ($nat.State -eq "available" -and $nat.SubnetId -eq $ra.PublicSubnetId -and $nat.NatGatewayAddresses[0].PublicIp -eq $ra.NatPublicIp)

$rtPub = (DocJson (aws ec2 describe-route-tables --route-table-ids $ra.PublicRouteTableId --region $Region --output json)).RouteTables[0]
$rtPri = (DocJson (aws ec2 describe-route-tables --route-table-ids $ra.PrivateRouteTableId --region $Region --output json)).RouteTables[0]
$routePub = $rtPub.Routes | Where-Object { $_.DestinationCidrBlock -eq "0.0.0.0/0" }
$routePri = $rtPri.Routes | Where-Object { $_.DestinationCidrBlock -eq "0.0.0.0/0" }
$ganPub = SoPhanTu ($rtPub.Associations | Where-Object { $_.SubnetId -eq $ra.PublicSubnetId })
$ganPri = SoPhanTu ($rtPri.Associations | Where-Object { $_.SubnetId -eq $ra.PrivateSubnetId })
KiemTra "TC06" "Public RT 0.0.0.0/0 -> IGW gan public subnet; Private RT 0.0.0.0/0 -> NAT gan private subnet" ($routePub.GatewayId -eq $ra.InternetGatewayId -and $routePri.NatGatewayId -eq $ra.NatGatewayId -and $ganPub -eq 1 -and $ganPri -eq 1)

$dsg = (DocJson (aws ec2 describe-security-groups --group-ids $ra.DefaultSgId --region $Region --output json)).SecurityGroups[0]
KiemTra "TC07" "Default SG khong con rule inbound va outbound" ((SoPhanTu $dsg.IpPermissions) -eq 0 -and (SoPhanTu $dsg.IpPermissionsEgress) -eq 0)

$pubSg = (DocJson (aws ec2 describe-security-groups --group-ids $ra.PublicSgId --region $Region --output json)).SecurityGroups[0]
$vaoPub = $pubSg.IpPermissions
KiemTra "TC08" "SG public chi co 1 rule: SSH 22 tu $($vaoPub[0].IpRanges[0].CidrIp)" ((SoPhanTu $vaoPub) -eq 1 -and $vaoPub[0].FromPort -eq 22 -and $vaoPub[0].ToPort -eq 22 -and (SoPhanTu $vaoPub[0].IpRanges) -eq 1 -and $vaoPub[0].IpRanges[0].CidrIp -like "*/32")

$priSg = (DocJson (aws ec2 describe-security-groups --group-ids $ra.PrivateSgId --region $Region --output json)).SecurityGroups[0]
$vaoPri = $priSg.IpPermissions
KiemTra "TC09" "SG private chi nhan SSH 22 tu SG public" ((SoPhanTu $vaoPri) -eq 1 -and $vaoPri[0].FromPort -eq 22 -and $vaoPri[0].UserIdGroupPairs[0].GroupId -eq $ra.PublicSgId -and (SoPhanTu $vaoPri[0].IpRanges) -eq 0)

$cauHinh = Join-Path $HOME ".ssh\nt548_lab02_cfn_config"
$knownHosts = Join-Path $HOME ".ssh\known_hosts_nt548_lab02_cfn"
$khoa = $KhoaSsh
$khoaTrongConfig = $KhoaSsh -replace "\\", "/"
Remove-Item $knownHosts -ErrorAction SilentlyContinue
@"
Host cfn-bastion
  HostName $($ra.BastionPublicIp)
  User ec2-user
  IdentityFile "$khoaTrongConfig"
  StrictHostKeyChecking accept-new
  UserKnownHostsFile ~/.ssh/known_hosts_nt548_lab02_cfn

Host cfn-private
  HostName $($ra.PrivateIp)
  User ec2-user
  IdentityFile "$khoaTrongConfig"
  ProxyJump cfn-bastion
  StrictHostKeyChecking accept-new
  UserKnownHostsFile ~/.ssh/known_hosts_nt548_lab02_cfn
"@ | Set-Content $cauHinh -Encoding ascii

function ChayQuaSsh([string]$may, [string]$lenh) {
    for ($lan = 1; $lan -le 6; $lan++) {
        $kq = ssh -F $cauHinh -o BatchMode=yes -o ConnectTimeout=10 $may $lenh 2>$null
        if ($LASTEXITCODE -eq 0) { return ($kq | Out-String).Trim() }
        Start-Sleep -Seconds 10
    }
    return ""
}

$tenBastion = ChayQuaSsh "cfn-bastion" "hostname"
KiemTra "TC10" "SSH vao bastion $($ra.BastionPublicIp) -> $tenBastion" ($tenBastion -like "ip-10-0-1-*")

$ipPublicCuaPrivate = aws ec2 describe-instances --instance-ids $ra.PrivateInstanceId --region $Region --query "Reservations[0].Instances[0].PublicIpAddress" --output text
$tenPrivate = ChayQuaSsh "cfn-private" "hostname"
KiemTra "TC11" "May private khong co IP public, vao duoc qua bastion -> $tenPrivate" ($ipPublicCuaPrivate -eq "None" -and $tenPrivate -like "ip-10-0-2-*")

$ipRaNgoai = ChayQuaSsh "cfn-private" "curl -s https://checkip.amazonaws.com"
KiemTra "TC12" "May private ra Internet qua NAT: $ipRaNgoai = $($ra.NatPublicIp)" ($ipRaNgoai -eq $ra.NatPublicIp)

ssh -i $khoa -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=no -o UserKnownHostsFile=$knownHosts "ec2-user@$($ra.PrivateIp)" exit 2>$null
KiemTra "TC13" "SSH thang vao may private $($ra.PrivateIp) (khong qua bastion) bi chan" ($LASTEXITCODE -ne 0)

Write-Host ""
Write-Host "Ket qua: $($script:dat) dat, $($script:truot) truot (tong 13 test case)"
if ($script:truot -gt 0) { exit 1 }
