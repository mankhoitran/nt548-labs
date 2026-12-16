#!/usr/bin/env bash
set -uo pipefail

vung="${AWS_REGION:-us-east-1}"
ra="$(terraform output -json)"
lay() { jq -r --arg k "$1" '.[$k].value' <<<"$ra"; }
aws_q() { aws --region "$vung" "$@" --output text 2>/dev/null; }

vpc_id="$(lay vpc_id)"
pub_subnet="$(lay public_subnet_id)"
pri_subnet="$(lay private_subnet_id)"
igw_id="$(lay igw_id)"
default_sg="$(lay default_sg_id)"
nat_id="$(lay nat_gateway_id)"
nat_ip="$(lay nat_public_ip)"
pub_rt="$(lay public_rt_id)"
pri_rt="$(lay private_rt_id)"
pub_sg="$(lay public_sg_id)"
pri_sg="$(lay private_sg_id)"
bastion_ip="$(lay bastion_public_ip)"
private_ip="$(lay private_ip)"
flow_bucket="$(lay flow_log_bucket)"

dat=0
truot=0
bang="| Ma | Kiem tra | Ket qua |\n| --- | --- | --- |\n"

kiem_tra() {
  local ma="$1" mo_ta="$2" ket_qua="$3"
  if [ "$ket_qua" = "true" ]; then
    echo "[PASS] $ma $mo_ta"
    bang+="| $ma | $mo_ta | Dat |\n"
    dat=$((dat + 1))
  else
    echo "[FAIL] $ma $mo_ta"
    bang+="| $ma | $mo_ta | **Truot** |\n"
    truot=$((truot + 1))
  fi
}

la() { [ "$1" = "$2" ] && echo true || echo false; }
phang() { printf '%s' "$1" | tr -s '[:space:]' ' ' | sed 's/^ //; s/ $//'; }

cidr="$(aws_q ec2 describe-vpcs --vpc-ids "$vpc_id" --query 'Vpcs[0].CidrBlock')"
dns="$(aws_q ec2 describe-vpc-attribute --vpc-id "$vpc_id" --attribute enableDnsHostnames --query 'EnableDnsHostnames.Value')"
kiem_tra TC01 "VPC co CIDR 10.0.0.0/16 va bat DNS hostnames" "$(la "$cidr $dns" "10.0.0.0/16 True")"

pub="$(aws_q ec2 describe-subnets --subnet-ids "$pub_subnet" --query 'Subnets[0].[CidrBlock,MapPublicIpOnLaunch]')"
kiem_tra TC02 "Public subnet 10.0.1.0/24, khong tu gan IP public" "$(la "$(phang "$pub")" "10.0.1.0/24 False")"

pri="$(aws_q ec2 describe-subnets --subnet-ids "$pri_subnet" --query 'Subnets[0].[CidrBlock,MapPublicIpOnLaunch]')"
kiem_tra TC03 "Private subnet 10.0.2.0/24, khong tu gan IP public" "$(la "$(phang "$pri")" "10.0.2.0/24 False")"

igw="$(aws_q ec2 describe-internet-gateways --internet-gateway-ids "$igw_id" --query 'InternetGateways[0].Attachments[0].[VpcId,State]')"
kiem_tra TC04 "Internet Gateway gan vao VPC" "$(la "$(phang "$igw")" "$vpc_id available")"

nat="$(aws_q ec2 describe-nat-gateways --nat-gateway-ids "$nat_id" --query 'NatGateways[0].[State,SubnetId,NatGatewayAddresses[0].PublicIp]')"
kiem_tra TC05 "NAT Gateway available, nam trong public subnet, co Elastic IP" "$(la "$(phang "$nat")" "available $pub_subnet $nat_ip")"

r_pub="$(aws_q ec2 describe-route-tables --route-table-ids "$pub_rt" --query "RouteTables[0].[Routes[?DestinationCidrBlock=='0.0.0.0/0'].GatewayId | [0], Associations[?SubnetId=='$pub_subnet'] | length(@)]")"
r_pri="$(aws_q ec2 describe-route-tables --route-table-ids "$pri_rt" --query "RouteTables[0].[Routes[?DestinationCidrBlock=='0.0.0.0/0'].NatGatewayId | [0], Associations[?SubnetId=='$pri_subnet'] | length(@)]")"
kiem_tra TC06 "Public RT 0.0.0.0/0 -> IGW, private RT 0.0.0.0/0 -> NAT, gan dung subnet" "$(la "$(phang "$r_pub") $(phang "$r_pri")" "$igw_id 1 $nat_id 1")"

dsg="$(aws_q ec2 describe-security-groups --group-ids "$default_sg" --query 'SecurityGroups[0].[length(IpPermissions), length(IpPermissionsEgress)]')"
kiem_tra TC07 "Default SG khong con rule nao" "$(la "$(phang "$dsg")" "0 0")"

sg_pub="$(aws --region "$vung" ec2 describe-security-groups --group-ids "$pub_sg" --query 'SecurityGroups[0].IpPermissions' --output json)"
tc08="$(jq -r 'length == 1 and .[0].FromPort == 22 and .[0].ToPort == 22 and (.[0].IpRanges | length) == 1 and (.[0].IpRanges[0].CidrIp | endswith("/32")) and (.[0].IpRanges[0].CidrIp != "0.0.0.0/0")' <<<"$sg_pub")"
kiem_tra TC08 "SG public chi co 1 rule: SSH 22 tu mot IP /32" "$tc08"

sg_pri="$(aws --region "$vung" ec2 describe-security-groups --group-ids "$pri_sg" --query 'SecurityGroups[0].IpPermissions' --output json)"
tc09="$(jq -r --arg sg "$pub_sg" 'length == 1 and .[0].FromPort == 22 and .[0].UserIdGroupPairs[0].GroupId == $sg and (.[0].IpRanges | length) == 0' <<<"$sg_pri")"
kiem_tra TC09 "SG private chi nhan SSH 22 tu SG public" "$tc09"

bastion="$(aws_q ec2 describe-instances --filters "Name=ip-address,Values=$bastion_ip" --query 'Reservations[0].Instances[0].[State.Name,SubnetId,MetadataOptions.HttpTokens,Monitoring.State]')"
kiem_tra TC10 "Bastion running o public subnet, co IP public, IMDSv2, detailed monitoring" "$(la "$(phang "$bastion")" "running $pub_subnet required enabled")"

may_rieng="$(aws_q ec2 describe-instances --filters "Name=private-ip-address,Values=$private_ip" "Name=vpc-id,Values=$vpc_id" --query 'Reservations[0].Instances[0].[State.Name,SubnetId,PublicIpAddress,MetadataOptions.HttpTokens]')"
kiem_tra TC11 "May private running o private subnet, khong co IP public, IMDSv2" "$(la "$(phang "$may_rieng")" "running $pri_subnet None required")"

flow="$(aws_q ec2 describe-flow-logs --filter "Name=resource-id,Values=$vpc_id" --query 'FlowLogs[0].[FlowLogStatus,TrafficType,LogDestinationType,LogDestination]')"
kiem_tra TC14 "VPC Flow Logs ACTIVE, ghi moi luong vao S3 $flow_bucket" "$(la "$(phang "$flow")" "ACTIVE ALL s3 arn:aws:s3:::$flow_bucket")"

echo
echo "Ket qua: $dat dat, $truot truot"

if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  {
    echo "### Kiem tra ha tang sau khi trien khai"
    echo
    printf "%b" "$bang"
    echo
    echo "**Ket qua: $dat dat, $truot truot.** TC12 va TC13 can SSH tu may quan tri nen chay thu cong (xem README)."
  } >> "$GITHUB_STEP_SUMMARY"
fi

[ "$truot" -eq 0 ]
