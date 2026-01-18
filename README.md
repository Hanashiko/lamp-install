# 🚀 LAMP Stack Auto-Installer

[![Ubuntu](https://img.shields.io/badge/Ubuntu-20.04%20|%2022.04%20|%2024.04-orange?logo=ubuntu)](https://ubuntu.com/)
[![Apache](https://img.shields.io/badge/Apache-2.4-D22128?logo=apache)](https://httpd.apache.org/)
[![PHP](https://img.shields.io/badge/PHP-8.1%20|%208.2%20|%208.3-777BB4?logo=php)](https://php.net/)
[![MySQL](https://img.shields.io/badge/MySQL-8.0-4479A1?logo=mysql&logoColor=white)](https://mysql.com/)
[![MariaDB](https://img.shields.io/badge/MariaDB-10.11-003545?logo=mariadb)](https://mariadb.org/)
[![License](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Інтерактивний bash-скрипт для автоматичного розгортання LAMP стеку (Linux, Apache, MySQL/MariaDB, PHP) на Ubuntu серверах.

![LAMP Installer Demo](https://img.shields.io/badge/demo-interactive-brightgreen)

## 📋 Зміст

- [Можливості](#-можливості)
- [Вимоги](#-вимоги)
- [Швидкий старт](#-швидкий-старт)
- [Використання](#-використання)
- [Опції встановлення](#-опції-встановлення)
- [Модулі Apache](#-модулі-apache)
- [Структура файлів](#-структура-файлів)
- [Після встановлення](#-після-встановлення)
- [Робота з .htaccess](#-робота-з-htaccess)
- [Усунення несправностей](#-усунення-несправностей)
- [Внесок у проєкт](#-внесок-у-проєкт)
- [Ліцензія](#-ліцензія)

## ✨ Можливості

- 🎯 **Інтерактивне меню** — простий вибір компонентів
- 🔄 **Вибір версії PHP** — підтримка 8.1, 8.2, 8.3
- 🗄️ **MySQL або MariaDB** — на ваш вибір
- 🔐 **Автоматична генерація паролів** — безпечні випадкові паролі
- 📊 **phpMyAdmin** — опціональне встановлення (доступ через `/phpmyadmin`)
- 🔒 **Let's Encrypt SSL** — автоматичне налаштування Certbot
- 🌐 **Віртуальні хости** — готові конфігурації з .htaccess
- 🛡️ **Модулі безпеки** — mod_headers, mod_ssl
- ⚡ **Оптимізація** — mod_deflate, mod_expires, mod_rewrite
- 📝 **Детальне логування** — всі дії записуються в лог

## 📌 Вимоги

- **ОС:** Ubuntu 20.04 / 22.04 / 24.04 LTS
- **Права:** root або sudo
- **RAM:** мінімум 512 MB (рекомендовано 1 GB+)
- **Диск:** мінімум 2 GB вільного місця
- **Мережа:** доступ до інтернету

## 🚀 Швидкий старт

### Один рядок для встановлення:

```bash
curl -sL https://raw.githubusercontent.com/Hanashiko/lamp-install/master/main.sh | sudo bash
```

### Або крок за кроком:

```bash
# Клонуємо репозиторій
git clone https://github.com/Hanashiko/lamp-install.git

# Переходимо в директорію
cd lamp-install

# Робимо скрипт виконуваним
chmod +x main.sh

# Запускаємо
sudo ./main.sh
```

## 📖 Використання

Після запуску скрипта ви побачите інтерактивне меню:

```
╔═══════════════════════════════════════════════════════╗
║         LAMP Stack Installer for Ubuntu               ║
╠═══════════════════════════════════════════════════════╣
║  L - Linux (Ubuntu)                                   ║
║  A - Apache (HTTP Server)                             ║
║  M - MySQL/MariaDB                                    ║
║  P - PHP                                              ║
╚═══════════════════════════════════════════════════════╝

Оберіть опції встановлення:

1. Версія PHP:
   1) PHP 8.1
   2) PHP 8.2
   3) PHP 8.3 (рекомендовано)
   Ваш вибір [3]:
```

Просто відповідайте на запитання, і скрипт зробить все автоматично.

## ⚙️ Опції встановлення

| Опція | Опис | За замовчуванням |
|-------|------|------------------|
| **PHP версія** | 8.1 / 8.2 / 8.3 | 8.3 |
| **База даних** | MySQL 8.0 / MariaDB 10.11 | MySQL |
| **Пароль БД** | Власний або автогенерація | Автогенерація |
| **phpMyAdmin** | Веб-інтерфейс для БД | Ні |
| **Certbot** | SSL сертифікати Let's Encrypt | Ні |
| **Віртуальний хост** | Готова конфігурація для домену | Ні |

## 🔧 Модулі Apache

Скрипт автоматично активує наступні модулі:

| Модуль | Опис | Статус |
|--------|------|--------|
| `mod_rewrite` | URL rewriting для ЧПУ | ✅ Активовано |
| `mod_ssl` | HTTPS підтримка | ✅ Активовано |
| `mod_headers` | Керування HTTP заголовками | ✅ Активовано |
| `mod_deflate` | Gzip стиснення | ✅ Активовано |
| `mod_expires` | Кешування статичних файлів | ✅ Активовано |
| `mod_php` | Обробка PHP файлів | ✅ Активовано |

### Активація додаткових модулів

```bash
# Перегляд доступних модулів
apache2ctl -M

# Активація модуля
sudo a2enmod module_name

# Деактивація модуля
sudo a2dismod module_name

# Перезапуск Apache
sudo systemctl restart apache2
```

## 📁 Структура файлів

Після встановлення:

```
/
├── etc/
│   ├── apache2/
│   │   ├── apache2.conf            # Головний конфіг Apache
│   │   ├── sites-available/        # Доступні сайти
│   │   │   ├── 000-default.conf
│   │   │   └── example.com.conf
│   │   ├── sites-enabled/          # Активні сайти
│   │   ├── mods-available/         # Доступні модулі
│   │   ├── mods-enabled/           # Активні модулі
│   │   └── conf-available/         # Додаткові конфіги
│   │       ├── security-custom.conf
│   │       ├── performance.conf
│   │       └── phpmyadmin.conf
│   └── php/
│       └── 8.3/
│           ├── apache2/
│           │   └── php.ini         # PHP конфіг для Apache
│           └── cli/
│               └── php.ini         # PHP конфіг для CLI
├── var/
│   ├── www/
│   │   ├── html/                   # Document root за замовчуванням
│   │   │   └── index.php
│   │   └── example.com/            # Віртуальний хост
│   │       ├── public/
│   │       │   ├── index.php
│   │       │   └── .htaccess
│   │       └── logs/
│   │           ├── access.log
│   │           └── error.log
│   └── log/
│       ├── apache2/                # Логи Apache
│       └── lamp-install.log        # Лог встановлення
├── usr/
│   └── share/
│       └── phpmyadmin/             # phpMyAdmin (якщо встановлено)
└── root/
    └── .lamp_credentials           # Збережені паролі
```

## 🔧 Після встановлення

### Перевірка статусу сервісів

```bash
# Apache
sudo systemctl status apache2

# MySQL
sudo systemctl status mysql

# MariaDB (якщо обрано)
sudo systemctl status mariadb
```

### Перевірка роботи

Відкрийте в браузері:
- **Головна сторінка:** `http://YOUR_SERVER_IP`
- **phpMyAdmin:** `http://YOUR_SERVER_IP/phpmyadmin` (якщо встановлено)
- **PHP Info:** `http://YOUR_SERVER_IP?phpinfo=1`

### Отримання SSL сертифіката

```bash
# Для одного домену
sudo certbot --apache -d example.com

# Для домену з www
sudo certbot --apache -d example.com -d www.example.com

# Автоматичне оновлення (вже налаштовано)
sudo certbot renew --dry-run
```

### Створення нового віртуального хоста

```bash
# Створюємо директорії
sudo mkdir -p /var/www/newsite.com/{public,logs}
sudo chown -R www-data:www-data /var/www/newsite.com

# Створюємо конфіг
sudo nano /etc/apache2/sites-available/newsite.com.conf
```

Приклад конфігурації:

```apache
<VirtualHost *:80>
    ServerName newsite.com
    ServerAlias www.newsite.com
    
    DocumentRoot /var/www/newsite.com/public
    
    <Directory /var/www/newsite.com/public>
        Options -Indexes +FollowSymLinks
        AllowOverride All
        Require all granted
    </Directory>
    
    ErrorLog /var/www/newsite.com/logs/error.log
    CustomLog /var/www/newsite.com/logs/access.log combined
</VirtualHost>
```

```bash
# Активуємо сайт
sudo a2ensite newsite.com.conf

# Перевіряємо та перезапускаємо
sudo apache2ctl configtest && sudo systemctl reload apache2
```

### Корисні команди

```bash
# Перезапуск Apache
sudo systemctl restart apache2

# Плавне перезавантаження (без розриву з'єднань)
sudo systemctl reload apache2

# Тест конфігурації
sudo apache2ctl configtest

# Список активних модулів
sudo apache2ctl -M

# Список активних сайтів
sudo a2query -s

# Перегляд логів в реальному часі
sudo tail -f /var/log/apache2/error.log

# Перегляд паролю БД
sudo cat /root/.lamp_credentials
```

## 📄 Робота з .htaccess

Скрипт створює готовий `.htaccess` для віртуальних хостів:

### Базовий .htaccess

```apache
# Включаємо mod_rewrite
RewriteEngine On

# Перенаправлення на HTTPS
RewriteCond %{HTTPS} off
RewriteRule ^(.*)$ https://%{HTTP_HOST}%{REQUEST_URI} [L,R=301]

# Перенаправлення www на non-www
RewriteCond %{HTTP_HOST} ^www\.(.*)$ [NC]
RewriteRule ^(.*)$ https://%1/$1 [R=301,L]

# Front Controller (Laravel, WordPress, тощо)
RewriteCond %{REQUEST_FILENAME} !-f
RewriteCond %{REQUEST_FILENAME} !-d
RewriteRule ^(.*)$ index.php [QSA,L]
```

### Захист від доступу

```apache
# Забороняємо доступ до прихованих файлів
<FilesMatch "^\.">
    Require all denied
</FilesMatch>

# Забороняємо доступ до конфігураційних файлів
<FilesMatch "\.(env|ini|log|yml|yaml|json)$">
    Require all denied
</FilesMatch>

# Захист директорії
<Directory "/var/www/site/private">
    Require all denied
</Directory>
```

### Кешування статики

```apache
<IfModule mod_expires.c>
    ExpiresActive On
    
    # Зображення
    ExpiresByType image/jpeg "access plus 1 month"
    ExpiresByType image/png "access plus 1 month"
    ExpiresByType image/gif "access plus 1 month"
    ExpiresByType image/webp "access plus 1 month"
    ExpiresByType image/svg+xml "access plus 1 month"
    
    # CSS та JS
    ExpiresByType text/css "access plus 1 week"
    ExpiresByType application/javascript "access plus 1 week"
    
    # Шрифти
    ExpiresByType font/woff2 "access plus 1 year"
    ExpiresByType font/woff "access plus 1 year"
</IfModule>
```

### Gzip стиснення

```apache
<IfModule mod_deflate.c>
    AddOutputFilterByType DEFLATE text/html text/plain text/xml
    AddOutputFilterByType DEFLATE text/css text/javascript
    AddOutputFilterByType DEFLATE application/javascript application/json
    AddOutputFilterByType DEFLATE application/xml application/xhtml+xml
</IfModule>
```

## 🛠️ Усунення несправностей

### Apache не запускається

```bash
# Перевірте синтаксис конфігурації
sudo apache2ctl configtest

# Перегляньте логи
sudo journalctl -u apache2 -n 50

# Перевірте порт 80
sudo lsof -i :80
```

### Помилка 403 Forbidden

```bash
# Перевірте права на директорію
sudo chown -R www-data:www-data /var/www/site
sudo chmod -R 755 /var/www/site

# Перевірте AllowOverride в конфізі
# Має бути: AllowOverride All
```

### Помилка 500 Internal Server Error

```bash
# Перегляньте лог помилок
sudo tail -50 /var/log/apache2/error.log

# Перевірте синтаксис .htaccess
# Тимчасово перейменуйте для тесту
sudo mv /var/www/site/.htaccess /var/www/site/.htaccess.bak
```

### mod_rewrite не працює

```bash
# Перевірте чи активовано модуль
sudo a2query -m rewrite

# Активуйте якщо потрібно
sudo a2enmod rewrite
sudo systemctl restart apache2

# Перевірте AllowOverride в конфізі сайту
```

### PHP файли завантажуються замість виконання

```bash
# Перевірте чи активовано mod_php
sudo a2query -m php8.3

# Активуйте
sudo a2enmod php8.3
sudo systemctl restart apache2
```

### MySQL: доступ заборонено

```bash
# Скиньте пароль root
sudo mysql
ALTER USER 'root'@'localhost' IDENTIFIED WITH mysql_native_password BY 'new_password';
FLUSH PRIVILEGES;
exit;
```

### phpMyAdmin не відкривається

```bash
# Перевірте чи активовано конфіг
sudo a2query -c phpmyadmin

# Активуйте
sudo a2enconf phpmyadmin
sudo systemctl reload apache2
```

## 📊 Встановлені PHP модулі

| Модуль | Опис |
|--------|------|
| `libapache2-mod-php` | Модуль PHP для Apache |
| `php-cli` | Командний рядок PHP |
| `php-mysql` | Підтримка MySQL/MariaDB |
| `php-curl` | HTTP запити |
| `php-gd` | Обробка зображень |
| `php-mbstring` | Багатобайтові рядки |
| `php-xml` | Робота з XML |
| `php-zip` | Робота з архівами |
| `php-bcmath` | Математичні операції |
| `php-intl` | Інтернаціоналізація |
| `php-opcache` | Кешування байт-коду |
| `php-readline` | Інтерактивний режим CLI |

## 🔄 LAMP vs LEMP

| Характеристика | LAMP (Apache) | LEMP (Nginx) |
|----------------|---------------|--------------|
| **Конфігурація** | .htaccess на рівні директорії | Централізована в nginx.conf |
| **PHP обробка** | mod_php (в процесі Apache) | PHP-FPM (окремий процес) |
| **Споживання RAM** | Вище | Нижче |
| **Статичний контент** | Добре | Відмінно |
| **Гнучкість** | .htaccess дуже гнучкий | Потребує reload конфігу |
| **Популярність** | WordPress, Laravel | High-load, API |

## 🤝 Внесок у проєкт

Внески вітаються! Ось як ви можете допомогти:

1. **Fork** репозиторію
2. Створіть **branch** для вашої фічі (`git checkout -b feature/amazing-feature`)
3. **Commit** ваші зміни (`git commit -m 'Add amazing feature'`)
4. **Push** до branch (`git push origin feature/amazing-feature`)
5. Відкрийте **Pull Request**

### Ідеї для покращення

- [ ] Підтримка Debian
- [ ] Підтримка CentOS/Rocky Linux
- [ ] Автоматичне налаштування UFW firewall
- [ ] Встановлення Composer
- [ ] Встановлення Node.js
- [ ] Режим silent для автоматизації
- [ ] Інтеграція з WordPress/Laravel
- [ ] Backup конфігурації перед встановленням
- [ ] Підтримка Apache MPM Event + PHP-FPM

## 📜 Ліцензія

Цей проєкт ліцензовано під [MIT License](LICENSE).

## 🔗 Пов'язані проєкти

- [LEMP Installer](https://github.com/Hanashiko/lemp-install) — Nginx замість Apache
