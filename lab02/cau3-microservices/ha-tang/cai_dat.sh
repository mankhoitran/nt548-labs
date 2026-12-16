#!/usr/bin/env bash
set -euo pipefail

repo_url="$1"
goc=/opt/nt548-lab02/cau3-microservices
thu_muc_bi_mat=/etc/nt548
co_xong="$thu_muc_bi_mat/da-cai-xong"

if [ -f "$co_xong" ]; then
  echo "May chu da duoc cai dat truoc do, bo qua."
  exit 0
fi

export DEBIAN_FRONTEND=noninteractive
install -d -m 700 "$thu_muc_bi_mat"

buoc() {
  echo "== $(date '+%H:%M:%S') $* =="
}

buoc "Cau hinh kernel cho SonarQube"
cat > /etc/sysctl.d/99-sonarqube.conf <<'CAU_HINH'
vm.max_map_count=524288
fs.file-max=131072
CAU_HINH
sysctl --system

buoc "Cai Docker"
apt-get update -y
apt-get install -y docker.io docker-compose-v2 jq curl openssl
systemctl enable --now docker

buoc "Cai k3s (Kubernetes) va khai bao registry noi bo"
install -d -m 755 /etc/rancher/k3s
cat > /etc/rancher/k3s/registries.yaml <<'CAU_HINH'
mirrors:
  "localhost:5000":
    endpoint:
      - "http://localhost:5000"
CAU_HINH
curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="--disable traefik --write-kubeconfig-mode 600" sh -
until k3s kubectl get nodes >/dev/null 2>&1; do
  sleep 5
done
install -m 640 -o root -g 1000 /etc/rancher/k3s/k3s.yaml "$thu_muc_bi_mat/kubeconfig"

install -d -o 1000 -g 1000 -m 755 /var/jenkins_home

buoc "Chuan bi bien moi truong cho Docker Compose"
mat_khau_jenkins="$(openssl rand -hex 12)"
docker_gid="$(getent group docker | cut -d: -f3)"
imds_token="$(curl -fsS -X PUT http://169.254.169.254/latest/api/token -H 'X-aws-ec2-metadata-token-ttl-seconds: 60')"
ip_public="$(curl -fsS -H "X-aws-ec2-metadata-token: $imds_token" http://169.254.169.254/latest/meta-data/public-ipv4)"

ghi_env() {
  (
    umask 077
    cat > "$goc/jenkins/.env" <<CAU_HINH
DOCKER_GID=$docker_gid
JENKINS_ADMIN_PASSWORD=$mat_khau_jenkins
SONAR_TOKEN=$1
REPO_URL=$repo_url
JENKINS_URL=http://$ip_public:8080/
CAU_HINH
  )
}

ghi_env "chua-co"

buoc "Chay SonarQube va registry"
cd "$goc/jenkins"
docker compose up -d sonarqube registry

until [ "$(curl -s http://localhost:9000/api/system/status | jq -r '.status' 2>/dev/null)" = "UP" ]; do
  sleep 10
done

buoc "Doi mat khau admin SonarQube va tao token cho Jenkins"
tep_mk_sonar="$thu_muc_bi_mat/sonar-admin"
if [ -f "$tep_mk_sonar" ]; then
  mat_khau_sonar="$(cat "$tep_mk_sonar")"
else
  mat_khau_sonar="Nt548-$(openssl rand -hex 8)-Aa1"
  curl -fsS -u admin:admin -X POST "http://localhost:9000/api/users/change_password" \
    --data-urlencode "login=admin" \
    --data-urlencode "previousPassword=admin" \
    --data-urlencode "password=$mat_khau_sonar"
  ( umask 077; printf '%s' "$mat_khau_sonar" > "$tep_mk_sonar" )
fi
sonar_token="$(curl -fsS -u "admin:$mat_khau_sonar" -X POST "http://localhost:9000/api/user_tokens/generate" \
  --data-urlencode "name=jenkins-$(date +%s)" | jq -r '.token')"
if [ -z "$sonar_token" ] || [ "$sonar_token" = "null" ]; then
  echo "Khong tao duoc token SonarQube" >&2
  exit 1
fi

ghi_env "$sonar_token"

buoc "Build va chay Jenkins"
docker compose up -d --build jenkins

cat > "$thu_muc_bi_mat/thong-tin.txt" <<CAU_HINH
Jenkins:   http://$ip_public:8080   tai khoan admin / $mat_khau_jenkins
SonarQube: http://$ip_public:9000   tai khoan admin / $mat_khau_sonar
Ung dung:  http://$ip_public:30080  (co sau khi pipeline chay xong lan dau)
IP public doi sau moi lan Learner Lab dung va chay lai may; chay "terraform apply -refresh-only" de xem IP moi.
CAU_HINH
chmod 600 "$thu_muc_bi_mat/thong-tin.txt"
touch "$co_xong"
echo "Cai dat xong. Xem tai khoan: sudo cat $thu_muc_bi_mat/thong-tin.txt"
