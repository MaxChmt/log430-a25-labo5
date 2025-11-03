
set -e 
set -o pipefail

echo "Début du deploiement..."

APP_DIR="$HOME/app-labo05"
REPO_URL="https://github.com/MaxChmt/log430-a25-labo5.git"
REPO_BRANCH="main"
ENV_FILE=".env"

mkdir -p "$APP_DIR"
cd "$APP_DIR"

if [ -d ".git" ]; then
    echo "Mise à jour du dépôt existant..."
    git fetch origin "$REPO_BRANCH"
    git reset --hard "origin/$REPO_BRANCH"
else
    echo "Clonage du dépôt depuis GitHub..."
    git clone -b "$REPO_BRANCH" "$REPO_URL" .
fi

echo "Création du fichier .env"
cat > "$ENV_FILE" <<EOL
DB_HOST=mysql
DB_PORT=3306
DB_NAME=labo05_db
DB_USER=labo05
DB_PASS=${DB_PASS}
REDIS_HOST=redis
REDIS_PORT=6379
REDIS_DB=0
EOL

echo "Fichier .env mis à jour :"
cat "$ENV_FILE"

echo "Installation des dépendances Python..."
python3 -m pip install --upgrade pip
pip install -r requirements.txt

echo "Arrêt des conteneurs existants..."
docker compose down -v || true

echo "Reconstruction et démarrage des conteneurs..."
docker compose up -d --build


MYSQL_CONTAINER="mysql"
MYSQL_ROOT_PASSWORD="${DB_ROOT_PASSWORD:-root}"

echo "Attente que MySQL soit prêt..."
until docker exec "$MYSQL_CONTAINER" mysqladmin ping -uroot -p"$MYSQL_ROOT_PASSWORD" --silent &> /dev/null; do
    echo "MySQL non prêt, attente 15s..."
    sleep 15
done
echo "MySQL est prêt !"

echo "Initialisation de la base de données labo05_db..."
docker exec -i "$MYSQL_CONTAINER" mysql -uroot -p"$MYSQL_ROOT_PASSWORD" labo05_db < db-init/init.sql || true

echo "Deploiement terminé avec succès !"