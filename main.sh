#!/bin/bash

#===============================================
# LAMP Stack Auto-Installer for Ubuntu
# Version: 1.0
#===============================================

# Кольори для виводу
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Логування
LOG_FILE="/var/log/lamp-install.log"
exec 1> >(tee -a "$LOG_FILE") 2>&1

log() {
    echo -e "${GREEN}[$(date '+%Y-%m-%d %H:%M:%S')]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
    exit 1
}

warn() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

# Перевірка root
check_root() {
    if [[ $EUID -ne 0 ]]; then
        error "Цей скрипт потрібно запускати з правами root (sudo)"
    fi
}

# Перевірка дистрибутива
check_distro() {
    if [[ -f /etc/os-release ]]; then
        . /etc/os-release
        DISTRO=$ID
        VERSION=$VERSION_ID
        
        if [[ "$DISTRO" != "ubuntu" ]]; then
            error "Поки що підтримується тільки Ubuntu. Виявлено: $DISTRO"
        fi
        
        log "Виявлено: $PRETTY_NAME"
    else
        error "Не вдалося визначити дистрибутив"
    fi
}

# Конфігурація за замовчуванням
PHP_VERSION="8.3"
MYSQL_ROOT_PASS=""
DB_TYPE="mysql"
INSTALL_PHPMYADMIN=false
INSTALL_CERTBOT=false
CREATE_SAMPLE_VHOST=false
SAMPLE_DOMAIN=""
ENABLE_MOD_REWRITE=true
ENABLE_MOD_SSL=true
ENABLE_MOD_HEADERS=true

# Інтерактивне меню
show_menu() {
    clear
    echo -e "${BLUE}"
    echo "╔═══════════════════════════════════════════════════════╗"
    echo "║         LAMP Stack Installer for Ubuntu               ║"
    echo "╠═══════════════════════════════════════════════════════╣"
    echo "║  L - Linux (Ubuntu)                                   ║"
    echo "║  A - Apache (HTTP Server)                             ║"
    echo "║  M - MySQL/MariaDB                                    ║"
    echo "║  P - PHP                                              ║"
    echo "╚═══════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    echo ""
    echo "Оберіть опції встановлення:"
    echo ""
    
    # PHP версія
    echo -e "${YELLOW}1. Версія PHP:${NC}"
    echo "   1) PHP 8.1"
    echo "   2) PHP 8.2"
    echo "   3) PHP 8.3 (рекомендовано)"
    read -p "   Ваш вибір [3]: " php_choice
    case $php_choice in
        1) PHP_VERSION="8.1" ;;
        2) PHP_VERSION="8.2" ;;
        *) PHP_VERSION="8.3" ;;
    esac
    
    # База даних
    echo ""
    echo -e "${YELLOW}2. База даних:${NC}"
    echo "   1) MySQL 8.0"
    echo "   2) MariaDB 10.11"
    read -p "   Ваш вибір [1]: " db_choice
    case $db_choice in
        2) DB_TYPE="mariadb" ;;
        *) DB_TYPE="mysql" ;;
    esac
    
    # Пароль MySQL root
    echo ""
    echo -e "${YELLOW}3. Пароль для root користувача БД:${NC}"
    read -sp "   Введіть пароль (Enter для автогенерації): " MYSQL_ROOT_PASS
    echo ""
    if [[ -z "$MYSQL_ROOT_PASS" ]]; then
        MYSQL_ROOT_PASS=$(openssl rand -base64 16 | tr -d '/+=' | head -c 16)
        info "Згенеровано пароль: $MYSQL_ROOT_PASS"
    fi
    
    # phpMyAdmin
    echo ""
    read -p "4. Встановити phpMyAdmin? [y/N]: " pma_choice
    [[ "$pma_choice" =~ ^[Yy]$ ]] && INSTALL_PHPMYADMIN=true
    
    # Certbot
    echo ""
    read -p "5. Встановити Certbot (Let's Encrypt SSL)? [y/N]: " certbot_choice
    [[ "$certbot_choice" =~ ^[Yy]$ ]] && INSTALL_CERTBOT=true
    
    # Sample vhost
    echo ""
    read -p "6. Створити приклад віртуального хоста? [y/N]: " vhost_choice
    if [[ "$vhost_choice" =~ ^[Yy]$ ]]; then
        CREATE_SAMPLE_VHOST=true
        read -p "   Введіть домен (наприклад, example.com): " SAMPLE_DOMAIN
    fi
    
    # Підтвердження
    echo ""
    echo -e "${BLUE}═══════════════════════════════════════════════════════${NC}"
    echo "Буде встановлено:"
    echo "  • Apache 2.4 (з mod_rewrite, mod_ssl, mod_headers)"
    echo "  • PHP $PHP_VERSION з основними модулями"
    echo "  • $DB_TYPE"
    [[ "$INSTALL_PHPMYADMIN" == true ]] && echo "  • phpMyAdmin"
    [[ "$INSTALL_CERTBOT" == true ]] && echo "  • Certbot"
    [[ "$CREATE_SAMPLE_VHOST" == true ]] && echo "  • Віртуальний хост: $SAMPLE_DOMAIN"
    echo -e "${BLUE}═══════════════════════════════════════════════════════${NC}"
    echo ""
    
    read -p "Продовжити встановлення? [Y/n]: " confirm
    if [[ "$confirm" =~ ^[Nn]$ ]]; then
        echo "Встановлення скасовано."
        exit 0
    fi
}

# Оновлення системи
update_system() {
    log "Оновлення системи..."
    apt-get update || error "Не вдалося оновити список пакетів"
    apt-get upgrade -y || warn "Деякі пакети не вдалося оновити"
    apt-get install -y software-properties-common curl wget gnupg2 ca-certificates lsb-release apt-transport-https || error "Не вдалося встановити базові пакети"
    log "Систему оновлено"
}

# Встановлення Apache
install_apache() {
    log "Встановлення Apache..."
    
    apt-get install -y apache2 || error "Не вдалося встановити Apache"
    
    # Вмикаємо необхідні модулі
    log "Активація модулів Apache..."
    a2enmod rewrite || warn "Не вдалося активувати mod_rewrite"
    a2enmod ssl || warn "Не вдалося активувати mod_ssl"
    a2enmod headers || warn "Не вдалося активувати mod_headers"
    a2enmod deflate || warn "Не вдалося активувати mod_deflate"
    a2enmod expires || warn "Не вдалося активувати mod_expires"
    
    # Базова конфігурація безпеки
    cat > /etc/apache2/conf-available/security-custom.conf << 'SECURITYCONF'
# Приховуємо версію Apache
ServerTokens Prod
ServerSignature Off

# Безпека заголовків
Header always set X-Frame-Options "SAMEORIGIN"
Header always set X-Content-Type-Options "nosniff"
Header always set X-XSS-Protection "1; mode=block"
Header always set Referrer-Policy "strict-origin-when-cross-origin"

# Забороняємо доступ до .htaccess та .git
<DirectoryMatch "/\.">
    Require all denied
</DirectoryMatch>

# Забороняємо перегляд директорій
<Directory /var/www/>
    Options -Indexes +FollowSymLinks
    AllowOverride All
    Require all granted
</Directory>
SECURITYCONF

    a2enconf security-custom || warn "Не вдалося активувати конфіг безпеки"
    
    # Оптимізація Apache
    cat > /etc/apache2/conf-available/performance.conf << 'PERFCONF'
# Keep-Alive
KeepAlive On
MaxKeepAliveRequests 100
KeepAliveTimeout 5

# Compression
<IfModule mod_deflate.c>
    AddOutputFilterByType DEFLATE text/html text/plain text/xml text/css text/javascript
    AddOutputFilterByType DEFLATE application/javascript application/x-javascript
    AddOutputFilterByType DEFLATE application/json application/xml
</IfModule>

# Caching
<IfModule mod_expires.c>
    ExpiresActive On
    ExpiresByType image/jpg "access plus 1 month"
    ExpiresByType image/jpeg "access plus 1 month"
    ExpiresByType image/gif "access plus 1 month"
    ExpiresByType image/png "access plus 1 month"
    ExpiresByType image/webp "access plus 1 month"
    ExpiresByType image/svg+xml "access plus 1 month"
    ExpiresByType text/css "access plus 1 week"
    ExpiresByType application/javascript "access plus 1 week"
    ExpiresByType image/x-icon "access plus 1 year"
</IfModule>
PERFCONF

    a2enconf performance || warn "Не вдалося активувати конфіг продуктивності"
    
    # Встановлюємо ServerName щоб прибрати warning
    echo "ServerName localhost" > /etc/apache2/conf-available/servername.conf
    a2enconf servername
    
    # Тестова сторінка
    cat > /var/www/html/index.html << 'INDEXHTML'
<!DOCTYPE html>
<html>
<head>
    <title>Apache працює!</title>
    <style>
        body { font-family: Arial, sans-serif; max-width: 800px; margin: 50px auto; padding: 20px; text-align: center; }
        h1 { color: #c7254e; }
        .success { color: #27ae60; }
    </style>
</head>
<body>
    <h1>🚀 Apache працює!</h1>
    <p class="success">LAMP Stack успішно встановлено</p>
</body>
</html>
INDEXHTML

    systemctl enable apache2
    systemctl start apache2 || systemctl restart apache2
    
    log "Apache встановлено успішно"
}

# Встановлення PHP
install_php() {
    log "Встановлення PHP $PHP_VERSION..."
    
    # Додаємо репозиторій
    add-apt-repository -y ppa:ondrej/php || error "Не вдалося додати PHP репозиторій"
    apt-get update || error "Не вдалося оновити репозиторії"
    
    # Встановлюємо PHP та модуль для Apache
    apt-get install -y \
        php${PHP_VERSION} \
        libapache2-mod-php${PHP_VERSION} \
        php${PHP_VERSION}-cli \
        php${PHP_VERSION}-common \
        php${PHP_VERSION}-mysql \
        php${PHP_VERSION}-curl \
        php${PHP_VERSION}-gd \
        php${PHP_VERSION}-mbstring \
        php${PHP_VERSION}-xml \
        php${PHP_VERSION}-zip \
        php${PHP_VERSION}-bcmath \
        php${PHP_VERSION}-intl \
        php${PHP_VERSION}-opcache \
        php${PHP_VERSION}-readline || error "Не вдалося встановити PHP"
    
    # Активуємо модуль PHP для Apache
    a2enmod php${PHP_VERSION} || warn "Не вдалося активувати модуль PHP"
    
    # Вимикаємо інші версії PHP якщо є
    for v in 7.4 8.0 8.1 8.2 8.3; do
        if [[ "$v" != "$PHP_VERSION" ]]; then
            a2dismod php${v} 2>/dev/null || true
        fi
    done
    
    # Налаштування php.ini для Apache
    PHP_INI="/etc/php/${PHP_VERSION}/apache2/php.ini"
    if [[ -f "$PHP_INI" ]]; then
        sed -i "s/memory_limit = .*/memory_limit = 256M/" "$PHP_INI"
        sed -i "s/upload_max_filesize = .*/upload_max_filesize = 64M/" "$PHP_INI"
        sed -i "s/post_max_size = .*/post_max_size = 64M/" "$PHP_INI"
        sed -i "s/max_execution_time = .*/max_execution_time = 300/" "$PHP_INI"
        sed -i "s/;date.timezone =.*/date.timezone = Europe\/Kyiv/" "$PHP_INI"
    fi
    
    # Налаштування php.ini для CLI
    PHP_CLI_INI="/etc/php/${PHP_VERSION}/cli/php.ini"
    if [[ -f "$PHP_CLI_INI" ]]; then
        sed -i "s/memory_limit = .*/memory_limit = 512M/" "$PHP_CLI_INI"
        sed -i "s/;date.timezone =.*/date.timezone = Europe\/Kyiv/" "$PHP_CLI_INI"
    fi
    
    # Пріоритет PHP файлів в DirectoryIndex
    cat > /etc/apache2/mods-available/dir.conf << 'DIRCONF'
<IfModule mod_dir.c>
    DirectoryIndex index.php index.html index.cgi index.pl index.xhtml index.htm
</IfModule>
DIRCONF

    # Тестовий PHP файл
    cat > /var/www/html/index.php << 'PHPTEST'
<!DOCTYPE html>
<html>
<head>
    <title>LAMP Test</title>
    <style>
        body { font-family: Arial, sans-serif; max-width: 900px; margin: 30px auto; padding: 20px; }
        h1 { color: #c7254e; text-align: center; }
        .success { color: #27ae60; font-size: 1.2em; text-align: center; }
        .info-box { background: #f8f9fa; padding: 15px; border-radius: 5px; margin: 20px 0; border-left: 4px solid #c7254e; }
        table { width: 100%; border-collapse: collapse; margin-top: 20px; }
        td, th { padding: 8px; border: 1px solid #ddd; text-align: left; }
        th { background: #c7254e; color: white; }
    </style>
</head>
<body>
    <h1>🎉 LAMP Stack працює!</h1>
    <p class="success">Linux + Apache + MySQL/MariaDB + PHP</p>
    
    <div class="info-box">
        <h3>Інформація про сервер:</h3>
        <table>
            <tr><th>Параметр</th><th>Значення</th></tr>
            <tr><td>PHP версія</td><td><?php echo phpversion(); ?></td></tr>
            <tr><td>Web сервер</td><td><?php echo $_SERVER['SERVER_SOFTWARE']; ?></td></tr>
            <tr><td>Document Root</td><td><?php echo $_SERVER['DOCUMENT_ROOT']; ?></td></tr>
            <tr><td>Server Name</td><td><?php echo $_SERVER['SERVER_NAME']; ?></td></tr>
            <tr><td>PHP SAPI</td><td><?php echo php_sapi_name(); ?></td></tr>
        </table>
    </div>
    
    <div class="info-box">
        <h3>Перевірка MySQL/MariaDB:</h3>
        <?php
        if (extension_loaded('mysqli')) {
            echo '<p style="color: green;">✅ Модуль MySQLi завантажено</p>';
        } else {
            echo '<p style="color: red;">❌ Модуль MySQLi не знайдено</p>';
        }
        
        if (extension_loaded('pdo_mysql')) {
            echo '<p style="color: green;">✅ Модуль PDO MySQL завантажено</p>';
        } else {
            echo '<p style="color: red;">❌ Модуль PDO MySQL не знайдено</p>';
        }
        ?>
    </div>
    
    <div class="info-box">
        <h3>Завантажені PHP модулі:</h3>
        <p><?php echo implode(', ', get_loaded_extensions()); ?></p>
    </div>
    
    <hr>
    <p style="text-align: center; color: #666;">
        <a href="?phpinfo=1">Показати повний phpinfo()</a>
    </p>
    
    <?php
    if (isset($_GET['phpinfo'])) {
        phpinfo();
    }
    ?>
</body>
</html>
PHPTEST

    log "PHP $PHP_VERSION встановлено успішно"
}

# Встановлення MySQL
install_mysql() {
    log "Встановлення MySQL..."
    
    export DEBIAN_FRONTEND=noninteractive
    
    apt-get install -y mysql-server mysql-client || error "Не вдалося встановити MySQL"
    
    systemctl enable mysql
    systemctl start mysql
    
    # Чекаємо поки MySQL запуститься
    sleep 3
    
    # Налаштовуємо root пароль
    mysql -e "ALTER USER 'root'@'localhost' IDENTIFIED WITH mysql_native_password BY '${MYSQL_ROOT_PASS}';" 2>/dev/null || \
    mysql -e "ALTER USER 'root'@'localhost' IDENTIFIED BY '${MYSQL_ROOT_PASS}';" 2>/dev/null || \
    warn "Не вдалося встановити пароль root для MySQL"
    
    mysql -u root -p"${MYSQL_ROOT_PASS}" -e "FLUSH PRIVILEGES;" 2>/dev/null || true
    
    # Базове налаштування безпеки
    mysql -u root -p"${MYSQL_ROOT_PASS}" << 'MYSQLSECURE' 2>/dev/null || true
DELETE FROM mysql.user WHERE User='';
DELETE FROM mysql.user WHERE User='root' AND Host NOT IN ('localhost', '127.0.0.1', '::1');
DROP DATABASE IF EXISTS test;
DELETE FROM mysql.db WHERE Db='test' OR Db='test\\_%';
FLUSH PRIVILEGES;
MYSQLSECURE
    
    log "MySQL встановлено успішно"
}

# Встановлення MariaDB
install_mariadb() {
    log "Встановлення MariaDB..."
    
    export DEBIAN_FRONTEND=noninteractive
    
    apt-get install -y mariadb-server mariadb-client || error "Не вдалося встановити MariaDB"
    
    systemctl enable mariadb
    systemctl start mariadb
    
    sleep 3
    
    mysql -e "ALTER USER 'root'@'localhost' IDENTIFIED BY '${MYSQL_ROOT_PASS}';" 2>/dev/null || \
    warn "Не вдалося встановити пароль root для MariaDB"
    
    mysql -u root -p"${MYSQL_ROOT_PASS}" -e "FLUSH PRIVILEGES;" 2>/dev/null || true
    
    # Базове налаштування безпеки
    mysql -u root -p"${MYSQL_ROOT_PASS}" << 'MARIADBSECURE' 2>/dev/null || true
DELETE FROM mysql.user WHERE User='';
DELETE FROM mysql.user WHERE User='root' AND Host NOT IN ('localhost', '127.0.0.1', '::1');
DROP DATABASE IF EXISTS test;
DELETE FROM mysql.db WHERE Db='test' OR Db='test\\_%';
FLUSH PRIVILEGES;
MARIADBSECURE
    
    log "MariaDB встановлено успішно"
}

# Встановлення phpMyAdmin
install_phpmyadmin() {
    log "Встановлення phpMyAdmin..."
    
    # Завантажуємо phpMyAdmin
    PMA_VERSION="5.2.1"
    cd /tmp
    
    wget -q "https://files.phpmyadmin.net/phpMyAdmin/${PMA_VERSION}/phpMyAdmin-${PMA_VERSION}-all-languages.tar.gz" || {
        warn "Не вдалося завантажити phpMyAdmin"
        return
    }
    
    tar xzf "phpMyAdmin-${PMA_VERSION}-all-languages.tar.gz"
    rm -rf /usr/share/phpmyadmin
    mv "phpMyAdmin-${PMA_VERSION}-all-languages" /usr/share/phpmyadmin
    
    mkdir -p /usr/share/phpmyadmin/tmp
    chown -R www-data:www-data /usr/share/phpmyadmin
    chmod 755 /usr/share/phpmyadmin/tmp
    
    # Конфігурація phpMyAdmin
    BLOWFISH_SECRET=$(openssl rand -base64 32 | tr -d '/+=' | head -c 32)
    cp /usr/share/phpmyadmin/config.sample.inc.php /usr/share/phpmyadmin/config.inc.php
    sed -i "s/\$cfg\['blowfish_secret'\] = '';/\$cfg['blowfish_secret'] = '${BLOWFISH_SECRET}';/" /usr/share/phpmyadmin/config.inc.php
    
    # Apache конфігурація для phpMyAdmin
    cat > /etc/apache2/conf-available/phpmyadmin.conf << 'PMACONF'
Alias /phpmyadmin /usr/share/phpmyadmin

<Directory /usr/share/phpmyadmin>
    Options SymLinksIfOwnerMatch
    DirectoryIndex index.php
    
    <IfModule mod_php.c>
        php_admin_value upload_max_filesize 64M
        php_admin_value post_max_size 64M
        php_admin_value max_execution_time 300
        php_admin_value max_input_time 300
    </IfModule>
</Directory>

# Захист директорій
<Directory /usr/share/phpmyadmin/templates>
    Require all denied
</Directory>
<Directory /usr/share/phpmyadmin/libraries>
    Require all denied
</Directory>
PMACONF

    a2enconf phpmyadmin || warn "Не вдалося активувати конфіг phpMyAdmin"
    
    log "phpMyAdmin встановлено (доступний по /phpmyadmin)"
}

# Встановлення Certbot
install_certbot() {
    log "Встановлення Certbot..."
    
    apt-get install -y certbot python3-certbot-apache || warn "Не вдалося встановити Certbot"
    
    log "Certbot встановлено"
    info "Для отримання сертифіката: sudo certbot --apache -d yourdomain.com"
}

# Створення віртуального хоста
create_vhost() {
    local domain=$1
    
    if [[ -z "$domain" ]]; then
        warn "Домен не вказано, пропускаємо створення vhost"
        return
    fi
    
    log "Створення віртуального хоста для $domain..."
    
    # Створюємо директорії
    mkdir -p /var/www/$domain/public
    mkdir -p /var/www/$domain/logs
    chown -R www-data:www-data /var/www/$domain
    
    # Тестова сторінка
    cat > /var/www/$domain/public/index.php << VHOSTINDEX
<!DOCTYPE html>
<html>
<head>
    <title>$domain</title>
    <style>
        body { font-family: Arial, sans-serif; max-width: 800px; margin: 50px auto; padding: 20px; }
        h1 { color: #c7254e; }
        .success { color: #27ae60; font-size: 1.2em; }
        .info { background: #f8f9fa; padding: 15px; border-radius: 5px; margin: 20px 0; border-left: 4px solid #c7254e; }
    </style>
</head>
<body>
    <h1>🎉 Вітаємо!</h1>
    <p class="success">Сайт <strong>$domain</strong> успішно налаштовано!</p>
    <div class="info">
        <p><strong>PHP:</strong> <?php echo phpversion(); ?></p>
        <p><strong>Сервер:</strong> <?php echo \$_SERVER['SERVER_SOFTWARE']; ?></p>
        <p><strong>Document Root:</strong> <?php echo \$_SERVER['DOCUMENT_ROOT']; ?></p>
    </div>
</body>
</html>
VHOSTINDEX

    # .htaccess з базовими правилами
    cat > /var/www/$domain/public/.htaccess << 'HTACCESS'
# Включаємо mod_rewrite
RewriteEngine On

# Перенаправлення на HTTPS (розкоментуйте після отримання SSL)
# RewriteCond %{HTTPS} off
# RewriteRule ^(.*)$ https://%{HTTP_HOST}%{REQUEST_URI} [L,R=301]

# Базові правила для фреймворків (Laravel, WordPress, тощо)
RewriteCond %{REQUEST_FILENAME} !-f
RewriteCond %{REQUEST_FILENAME} !-d
RewriteRule ^(.*)$ index.php [QSA,L]

# Забороняємо доступ до прихованих файлів
<FilesMatch "^\.">
    Require all denied
</FilesMatch>

# Кешування статичних файлів
<IfModule mod_expires.c>
    ExpiresActive On
    ExpiresByType image/jpg "access plus 1 month"
    ExpiresByType image/jpeg "access plus 1 month"
    ExpiresByType image/png "access plus 1 month"
    ExpiresByType image/gif "access plus 1 month"
    ExpiresByType text/css "access plus 1 week"
    ExpiresByType application/javascript "access plus 1 week"
</IfModule>
HTACCESS

    # Apache VirtualHost конфігурація
    cat > /etc/apache2/sites-available/$domain.conf << VHOSTCONF
<VirtualHost *:80>
    ServerName $domain
    ServerAlias www.$domain
    
    DocumentRoot /var/www/$domain/public
    
    <Directory /var/www/$domain/public>
        Options -Indexes +FollowSymLinks
        AllowOverride All
        Require all granted
    </Directory>
    
    # Логи
    ErrorLog /var/www/$domain/logs/error.log
    CustomLog /var/www/$domain/logs/access.log combined
    
    # PHP налаштування для цього сайту
    <IfModule mod_php.c>
        php_value upload_max_filesize 64M
        php_value post_max_size 64M
        php_value max_execution_time 300
        php_value memory_limit 256M
    </IfModule>
</VirtualHost>

# SSL VirtualHost (розкоментуйте після отримання сертифіката)
#<VirtualHost *:443>
#    ServerName $domain
#    ServerAlias www.$domain
#    
#    DocumentRoot /var/www/$domain/public
#    
#    <Directory /var/www/$domain/public>
#        Options -Indexes +FollowSymLinks
#        AllowOverride All
#        Require all granted
#    </Directory>
#    
#    ErrorLog /var/www/$domain/logs/error.log
#    CustomLog /var/www/$domain/logs/access.log combined
#    
#    SSLEngine on
#    SSLCertificateFile /etc/letsencrypt/live/$domain/fullchain.pem
#    SSLCertificateKeyFile /etc/letsencrypt/live/$domain/privkey.pem
#</VirtualHost>
VHOSTCONF

    # Активуємо сайт
    a2ensite $domain.conf || warn "Не вдалося активувати сайт $domain"
    
    log "Віртуальний хост $domain створено"
}

# Фінальний звіт
show_summary() {
    echo ""
    echo -e "${GREEN}╔═══════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║       LAMP Stack встановлено успішно! 🎉              ║${NC}"
    echo -e "${GREEN}╚═══════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "${BLUE}Встановлені компоненти:${NC}"
    apache2 -v 2>&1 | head -1 | sed 's/^/  /'
    php -v 2>&1 | head -1 | sed 's/^/  PHP: /'
    echo "  Database: $DB_TYPE"
    echo ""
    echo -e "${BLUE}Активовані модулі Apache:${NC}"
    echo "  rewrite, ssl, headers, deflate, expires"
    echo ""
    echo -e "${YELLOW}Облікові дані БД:${NC}"
    echo "  Користувач: root"
    echo "  Пароль: $MYSQL_ROOT_PASS"
    echo ""
    echo -e "${BLUE}Шляхи:${NC}"
    echo "  Document Root: /var/www/html"
    echo "  Apache конфіги: /etc/apache2/sites-available/"
    echo "  PHP конфіг: /etc/php/${PHP_VERSION}/apache2/php.ini"
    echo "  Логи Apache: /var/log/apache2/"
    echo ""
    
    if [[ "$INSTALL_PHPMYADMIN" == true ]]; then
        echo -e "${BLUE}phpMyAdmin:${NC} http://YOUR_SERVER_IP/phpmyadmin"
        echo ""
    fi
    
    if [[ "$CREATE_SAMPLE_VHOST" == true && -n "$SAMPLE_DOMAIN" ]]; then
        echo -e "${BLUE}Віртуальний хост:${NC}"
        echo "  Домен: $SAMPLE_DOMAIN"
        echo "  Root: /var/www/$SAMPLE_DOMAIN/public"
        echo "  Логи: /var/www/$SAMPLE_DOMAIN/logs/"
        echo ""
        if [[ "$INSTALL_CERTBOT" == true ]]; then
            echo -e "${YELLOW}Для SSL сертифіката виконайте:${NC}"
            echo "  sudo certbot --apache -d $SAMPLE_DOMAIN -d www.$SAMPLE_DOMAIN"
            echo ""
        fi
    fi
    
    # Зберігаємо credentials
    cat > /root/.lamp_credentials << CREDS
LAMP Stack Credentials
======================
Database Root Password: $MYSQL_ROOT_PASS
Installation Date: $(date)
PHP Version: $PHP_VERSION
Database: $DB_TYPE
CREDS
    chmod 600 /root/.lamp_credentials
    
    echo -e "${YELLOW}Облікові дані збережено в: /root/.lamp_credentials${NC}"
    echo ""
    echo -e "${GREEN}Тест: curl http://localhost або відкрийте IP сервера в браузері${NC}"
}

# Головна функція
main() {
    check_root
    check_distro
    show_menu
    
    log "Початок встановлення LAMP Stack..."
    
    update_system
    install_apache
    install_php
    
    if [[ "$DB_TYPE" == "mariadb" ]]; then
        install_mariadb
    else
        install_mysql
    fi
    
    if [[ "$INSTALL_PHPMYADMIN" == true ]]; then
        install_phpmyadmin
    fi
    
    if [[ "$INSTALL_CERTBOT" == true ]]; then
        install_certbot
    fi
    
    if [[ "$CREATE_SAMPLE_VHOST" == true && -n "$SAMPLE_DOMAIN" ]]; then
        create_vhost "$SAMPLE_DOMAIN"
    fi
    
    # Перезапуск Apache
    log "Перезапуск Apache..."
    apache2ctl configtest && systemctl restart apache2 || {
        warn "Помилка конфігурації Apache, спробуємо виправити..."
        systemctl restart apache2
    }
    
    show_summary
    
    log "Встановлення завершено!"
}

# Запуск
main "$@"
