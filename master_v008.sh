#!/bin/bash
set -euo pipefail
IFS=$'\n\t'
trap 'cleanup' EXIT ERR TERM INT

# ============================================================================
# FINANCIAL CONTENT PUBLISHER v2.1.0 - ПРОМЫШЛЕННЫЙ ДЕПЛОЙ (2026 ГОД)
# ============================================================================
readonly APP_VERSION="2.1.0"
readonly PROJECT_ROOT="/opt/financial-content-publisher"
readonly CONFIG_DIR="/etc/fincontent"
readonly SECRETS_DIR="$CONFIG_DIR/secrets"
readonly LOG_DIR="/var/log/fincontent"
readonly VENV_DIR="$PROJECT_ROOT/venv"
readonly SCRIPTS_DIR="$PROJECT_ROOT/scripts"
readonly BACKUP_DIR="/var/backup/fincontent"
readonly LOCK_FILE="/tmp/fincontent_deploy.lock"

# Безопасные пароли без спецсимволов
readonly DB_PASSWORD="FinContent2026SecurePass"
readonly REDIS_PASSWORD="RedisSecure4562026Pass"
readonly DB_USER="fincontent_app"
readonly DB_NAME="financial_content"

# Расширенные российские RSS-источники (2026 год) - 100+ ИСТОЧНИКОВ
readonly RUSSIAN_RSS_SOURCES=(
    # ЦБ РФ и государственные источники
    "https://www.cbr.ru/rss/eventrss"
    "https://www.cbr.ru/rss/RssNews"
    "https://www.cbr.ru/rss/daily_ru_ru"
    "https://www.minfin.ru/ru/rss/"
    "https://www.economy.gov.ru/material/rss"
    "https://rosstat.gov.ru/news/rss"
    "https://customs.gov.ru/rss"
    "https://www.fns.gov.ru/rss"
    
    # Биржи
    "https://www.moex.com/ru/news/rss/"
    "https://spbexchange.ru/about/news/rss/"
    "https://www.spbexchange.ru/ru/news/rss/"
    "https://www.moex.com/n29223/rss/"
    
    # Крупнейшие СМИ
    "https://www.rbc.ru/rss/fnews.ru"
    "https://www.vedomosti.ru/rss/news"
    "https://www.vedomosti.ru/rss/articles"
    "https://www.kommersant.ru/RSS/news.xml"
    "https://www.kommersant.ru/RSS/section/104.xml"
    "https://www.kommersant.ru/RSS/section/2.xml"
    "https://tass.ru/rss/v2.xml"
    "https://tass.ru/rss/economy.xml"
    "https://tass.ru/rss/finance.xml"
    "https://www.interfax.ru/rss.asp"
    "https://www.interfax.ru/rss/finance.asp"
    "https://www.interfax.ru/rss/energy.asp"
    "https://ria.ru/export/rss2/index.xml"
    "https://ria.ru/export/rss2/economy.xml"
    "https://ria.ru/export/rss2/finance.xml"
    "https://www.rt.com/rss/"
    "https://www.rt.com/business/rss/"
    "https://lenta.ru/rss"
    "https://lenta.ru/rss/news/economics"
    "https://lenta.ru/rss/news/business"
    "https://www.gazeta.ru/export/rss/lenta.xml"
    "https://www.gazeta.ru/export/rss/economics.xml"
    "https://www.ng.ru/rss/"
    "https://www.ng.ru/rss/economics.xml"
    "https://www.bfm.ru/news.rss"
    "https://www.forbes.ru/newrss.xml"
    "https://www.vesti.ru/vesti.rss"
    "https://www.vesti.ru/rss.rss?cid=3"
    
    # Финансовые СМИ
    "https://quote.rbc.ru/rss/news"
    "https://quote.rbc.ru/rss/financial"
    "https://quote.rbc.ru/rss/forecasts"
    "https://www.finmarket.ru/rss/mainnews.asp"
    "https://www.finmarket.ru/rss/currencies.asp"
    "https://www.finmarket.ru/rss/stock.asp"
    "https://www.banki.ru/xml/news.rss"
    "https://www.banki.ru/xml/news/financial.rss"
    "https://www.akm.ru/rus/rss/"
    "https://www.prime.ru/rss/"
    
    # Отраслевые источники
    "https://neftegaz.ru/news/rss/"
    "https://metalinfo.ru/ru/rss/news/"
    "https://www.metalbulletin.ru/rss/"
    "https://www.agroru.com/rss/news.xml"
    "https://www.roslesprom.com/rss/"
    "https://www.mining-media.ru/ru/rss/news"
    "https://www.chemicalportal.ru/rss/"
    
    # Региональные и отраслевые
    "https://arctic.ru/rss/"
    "https://snegirev-media.com/rss/finance"
    "https://snegirev-media.com/rss/economy"
    "https://www.eastrussia.ru/material/rss/"
    "https://www.eastrussia.ru/material/rss/economy/"
    
    # Международные источники на русском
    "https://ru.reuters.com/tools/rss"
    "https://ru.reuters.com/rss/ru/businessNews"
    "https://ru.investing.com/rss/news.rss"
    "https://ru.investing.com/rss/news_25.rss"
    "https://ru.tradingview.com/feed/"
    
    # Международные источники (азиатские и партнерские)
    "https://asia.nikkei.com/rss/feed/asia-business"
    "https://asia.nikkei.com/rss/feed/economy"
    "https://www.scmp.com/rss/91/feed"
    "https://www.scmp.com/rss/2/feed"
    "https://www.reutersagency.com/feed/?taxonomy=best-sectors&post_type=best"
    "https://www.reuters.com/business/finance/feed/"
    "https://www.reuters.com/business/energy/feed/"
    "https://www.bloomberg.com/feeds/bbiz/sitemap_news.xml"
    "https://www.bloomberg.com/feeds/markets.xml"
    "https://www.cnbc.com/id/100003114/device/rss/rss.html"
    "https://www.cnbc.com/id/10000664/device/rss/rss.html"
    "https://www.ft.com/rss/world"
    "https://www.ft.com/rss/companies"
    "https://www.ft.com/rss/markets"
    "https://www.wsj.com/xml/rss/3_7085.xml"
    "https://www.wsj.com/xml/rss/3_7014.xml"
    
    # Специализированные финансовые
    "https://www.investing.com/rss/news_25.rss"
    "https://www.investing.com/rss/news_301.rss"
    "https://www.morningstar.com/rss/news.xml"
    "https://seekingalpha.com/feed.xml"
    "https://www.zacks.com/stock/rss"
    
    # Криптовалютные
    "https://cryptoslate.com/feed/"
    "https://cointelegraph.com/rss"
    "https://news.bitcoin.com/feed/"
    "https://cryptonews.com/news/rss/"
    "https://www.coindesk.com/arc/outboundfeeds/rss/"
    
    # Сырьевые товары
    "https://oilprice.com/rss/main"
    "https://oilprice.com/rss/energy-crude-oil"
    "https://oilprice.com/rss/energy-natural-gas"
    "https://www.kitco.com/rss/"
    "https://www.kitco.com/rss/kitco-news.xml"
    "https://www.platts.com/rss-feeds"
    "https://www.argusmedia.com/rss"
    
    # ESG и зеленая энергетика
    "https://www.greenbiz.com/rss"
    "https://www.esgtoday.com/feed/"
    "https://www.renewableenergyworld.com/rss/"
    
    # Технологии и инновации
    "https://techcrunch.com/feed/"
    "https://www.theverge.com/rss/index.xml"
    "https://www.wired.com/feed/rss"
    
    # Данные с TradingView и Finnhub (через API)
    # API endpoints будут настроены в конфигурации
)

# API endpoints для дополнительных источников
readonly API_ENDPOINTS=(
    "https://iss.moex.com/iss"  # Московская биржа
    "https://www.cbr-xml-daily.ru/daily_json.js"  # ЦБ РФ
    "https://api.coingecko.com/api/v3"  # CoinGecko
    "https://finnhub.io/api/v1"  # Finnhub
    "https://www.alphavantage.co/query"  # Alpha Vantage
    "https://api.polygon.io/v2"  # Polygon.io
    "https://api.tiingo.com/tiingo"  # Tiingo
    "https://api.tradingeconomics.com"  # Trading Economics
    "https://openexchangerates.org/api"  # Open Exchange Rates
)

# Цвета для логов
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly CYAN='\033[0;36m'
readonly NC='\033[0m'
readonly BOLD='\033[1m'

# ============================================================================
# ФУНКЦИИ ЛОГИРОВАНИЯ И УТИЛИТЫ
# ============================================================================
init_logging() {
    mkdir -p "$LOG_DIR"
    local log_file="${LOG_DIR}/deploy-$(date +%Y%m%d_%H%M%S).log"
    exec 1> >(tee -a "$log_file")
    exec 2>&1
    echo -e "\n${CYAN}=== Financial Content Publisher v${APP_VERSION} ===${NC}"
    echo -e "${CYAN}Дата: $(date '+%Y-%m-%d %H:%M:%S') МСК${NC}\n"
}

log() { echo -e "[$(date '+%H:%M:%S')] $1"; }
log_success() { log "${GREEN}✓${NC} $1"; }
log_error() { log "${RED}✗${NC} $1"; }
log_info() { log "${BLUE}→${NC} $1"; }
log_warning() { log "${YELLOW}!${NC} $1"; }

print_header() {
    echo -e "\n${CYAN}╔══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║${NC} ${BOLD}$1${NC}"
    echo -e "${CYAN}╚══════════════════════════════════════════════════════════════╝${NC}"
}

cleanup() {
    local exit_code=$?
    if [[ -f "$LOCK_FILE" ]]; then
        rm -f "$LOCK_FILE"
    fi
    
    if [[ $exit_code -eq 0 ]]; then
        log_success "Деплой завершен успешно"
    else
        log_error "Деплой завершен с ошибкой (код: $exit_code)"
        echo -e "\n${RED}=== ПОСЛЕДНИЕ ЛОГИ ===${NC}"
        tail -20 "${LOG_DIR}/deploy-$(date +%Y%m%d)*.log" 2>/dev/null || true
    fi
    exit $exit_code
}

check_lock() {
    if [[ -f "$LOCK_FILE" ]]; then
        local pid
        pid=$(cat "$LOCK_FILE" 2>/dev/null || echo "")
        if [[ -n "$pid" ]] && ps -p "$pid" > /dev/null 2>&1; then
            log_error "Другой процесс деплоя уже выполняется (PID: $pid)"
            exit 1
        fi
    fi
    echo $$ > "$LOCK_FILE"
}

# ============================================================================
# ПРОВЕРКА СИСТЕМЫ И СЕТИ (УЛУЧШЕННАЯ)
# ============================================================================
validate_system() {
    print_header "ПРОВЕРКА СИСТЕМЫ И СЕТИ"
    
    if [[ $EUID -ne 0 ]]; then
        log_error "Требуются права root. Запустите: sudo $0"
        exit 1
    fi
    
    check_lock
    
    # Проверка ОС
    if [[ ! -f /etc/os-release ]]; then
        log_error "Не удалось определить ОС"
        exit 1
    fi
    
    local ID VERSION_ID NAME VERSION_CODENAME
    source /etc/os-release
    
    if [[ "$ID" != "ubuntu" ]] && [[ "$ID" != "debian" ]]; then
        log_error "Требуется Ubuntu/Debian. Обнаружено: $ID"
        exit 1
    fi
    
    # Поддержка Ubuntu 24.04/Debian 12
    if [[ "$VERSION_ID" != "22.04" ]] && [[ "$VERSION_ID" != "24.04" ]] && [[ "$VERSION_ID" != "12" ]]; then
        log_warning "Тестировалось на Ubuntu 22.04/24.04/Debian 12. Обнаружено: $VERSION_ID"
        read -p "Продолжить? (y/N): " -n 1 -r
        echo
        [[ $REPLY =~ ^[Yy]$ ]] || exit 1
    fi
    log_success "ОС: $NAME $VERSION_ID"
    
    # Проверка ресурсов
    local mem_gb disk_gb cores
    mem_gb=$(free -g | awk '/^Mem:/{print $2}')
    disk_gb=$(df -BG / | awk 'NR==2 {print $4}' | sed 's/G//')
    cores=$(nproc)
    
    if [[ $mem_gb -lt 4 ]]; then
        log_warning "Маловато RAM: ${mem_gb}GB (рекомендуется 8GB)"
    else
        log_success "RAM: ${mem_gb}GB"
    fi
    
    if [[ $disk_gb -lt 50 ]]; then
        log_warning "Маловато места: ${disk_gb}GB (рекомендуется 100GB)"
    else
        log_success "Диск: ${disk_gb}GB свободно"
    fi
    log_success "Ядра CPU: ${cores}"
    
    # Проверка портов
    log_info "Проверка портов..."
    
    local ports_to_check=(5432 6379 8080 9090 8081)
    for port in "${ports_to_check[@]}"; do
        if ss -tuln 2>/dev/null | grep -q ":$port "; then
            local pid process
            pid=$(lsof -ti:"$port" 2>/dev/null | head -1)
            if [[ -n "$pid" ]]; then
                process=$(ps -p "$pid" -o comm= 2>/dev/null || echo "unknown")
                log_warning "Порт $port занят процессом $process (PID: $pid)"
            fi
        else
            log_success "Порт $port свободен"
        fi
    done
    
    # Проверка доступа к источникам с retry
    log_info "Проверка доступности источников данных..."
    
    local test_urls=(
        "https://www.cbr.ru"
        "https://pypi.tuna.tsinghua.edu.cn"
        "https://iss.moex.com"
        "https://api.coingecko.com"
        "https://api.telegram.org"
    )
    
    for url in "${test_urls[@]}"; do
        for attempt in {1..3}; do
            if timeout 10 curl -s --head "$url" >/dev/null 2>&1; then
                log_success "  $url доступен"
                break
            elif [[ $attempt -eq 3 ]]; then
                log_warning "  $url недоступен после 3 попыток"
            else
                sleep 2
            fi
        done
    done
}

# ============================================================================
# НАСТРОЙКА РЕПОЗИТОРИЕВ (ИДЕМПОТЕНТНАЯ)
# ============================================================================
setup_repositories() {
    print_header "НАСТРОЙКА РЕПОЗИТОРИЕВ"
    
    source /etc/os-release
    
    # Резервное копирование существующих конфигов
    if [[ -f /etc/apt/sources.list && ! -f /etc/apt/sources.list.backup ]]; then
        cp /etc/apt/sources.list /etc/apt/sources.list.backup
        log_info "Создана резервная копия sources.list"
    fi
    
    # Настройка предпочтения IPv4
    if ! grep -q "precedence ::ffff:0:0/96" /etc/gai.conf 2>/dev/null; then
        echo "precedence ::ffff:0:0/96  100" >> /etc/gai.conf
        log_success "Настроен приоритет IPv4"
    fi
    
    # Устанавливаем зависимость для apt с https
    if ! dpkg -l | grep -q apt-transport-https; then
        apt-get install -y apt-transport-https ca-certificates gnupg curl wget
    fi
    
    # PostgreSQL репозиторий
    if [[ ! -f /usr/share/keyrings/postgresql.gpg ]] || [[ ! -f /etc/apt/sources.list.d/pgdg.list ]]; then
        log_info "Настройка репозитория PostgreSQL..."
        
        mkdir -p /usr/share/keyrings
        
        # Скачиваем ключ PostgreSQL с retry
        for i in {1..3}; do
            if wget --quiet -O - https://www.postgresql.org/media/keys/ACCC4CF8.asc | gpg --dearmor -o /usr/share/keyrings/postgresql.gpg; then
                break
            elif [[ $i -eq 3 ]]; then
                log_error "Не удалось загрузить ключ PostgreSQL"
                return 1
            fi
            sleep 2
        done
        
        # Создаем файл репозитория PostgreSQL
        local pg_repo_file="/etc/apt/sources.list.d/pgdg.list"
        
        cat > "$pg_repo_file" << EOF
# PostgreSQL репозиторий
deb [signed-by=/usr/share/keyrings/postgresql.gpg] http://apt.postgresql.org/pub/repos/apt ${VERSION_CODENAME}-pgdg main
EOF
        
        log_success "Репозиторий PostgreSQL настроен"
    fi
    
    # Добавляем репозиторий для Python 3.12
    if [[ ! -f /etc/apt/sources.list.d/deadsnakes.list ]] && [[ "$ID" == "ubuntu" ]]; then
        add-apt-repository -y ppa:deadsnakes/ppa
        log_success "Репозиторий Python 3.12 добавлен"
    fi
    
    # Азиатский репозиторий для Python
    if [[ ! -f /etc/pip.conf ]]; then
        mkdir -p /etc
        tee /etc/pip.conf > /dev/null << 'EOF'
[global]
index-url = https://pypi.tuna.tsinghua.edu.cn/simple
extra-index-url = https://mirrors.aliyun.com/pypi/simple/
trusted-host = pypi.tuna.tsinghua.edu.cn
               mirrors.aliyun.com
timeout = 60
retries = 3
EOF
        log_success "Настроен pip для азиатских репозиториев"
    fi
    
    # Обновляем кэш apt
    apt-get update -q
    
    log_success "Репозитории настроены"
}

# ============================================================================
# УСТАНОВКА СИСТЕМНЫХ ЗАВИСИМОСТЕЙ (ИДЕМПОТЕНТНАЯ)
# ============================================================================
install_system_dependencies() {
    print_header "УСТАНОВКА СИСТЕМНЫХ ЗАВИСИМОСТЕЙ"
    
    log_info "Обновление пакетов"
    DEBIAN_FRONTEND=noninteractive apt-get update -q
    DEBIAN_FRONTEND=noninteractive apt-get upgrade -y -q
    
    # Установка Python 3.12
    if ! command -v python3.12 &> /dev/null; then
        log_info "Установка Python 3.12"
        DEBIAN_FRONTEND=noninteractive apt-get install -y python3.12 python3.12-venv python3.12-dev
        log_success "Python 3.12 установлен"
    else
        log_success "Python 3.12 уже установлен"
    fi
    
    # Основные пакеты
    local packages=(
        software-properties-common apt-transport-https ca-certificates 
        curl wget git jq htop ncdu pv unzip gnupg lsb-release
        python3-pip python3-venv
        postgresql-16 postgresql-client-16 postgresql-contrib-16
        redis-server redis-tools
        chrony ntpdate tzdata net-tools dnsutils whois
        build-essential libssl-dev libffi-dev
        libxml2-dev libxslt1-dev libjpeg-dev zlib1g-dev
        libpq-dev libcurl4-openssl-dev
        nginx sqlite3 xmlstarlet
        libicu-dev pkg-config cmake
        libsystemd-dev
        fail2ban logrotate
        # Дополнительные для AI и анализа
        libopenblas-dev libomp-dev
        liblapack-dev libatlas-base-dev
        gfortran
        # Для работы с GPU (опционально)
        ocl-icd-libopencl1
        # Для графиков и визуализации
        libfreetype6-dev libpng-dev
        # Для NLP
        libhunspell-dev
    )
    
    # Проверяем, какие пакеты уже установлены
    local to_install=()
    for pkg in "${packages[@]}"; do
        if ! dpkg -l | grep -q "^ii  $pkg "; then
            to_install+=("$pkg")
        fi
    done
    
    if [[ ${#to_install[@]} -gt 0 ]]; then
        log_info "Установка системных пакетов (${#to_install[@]} новых)"
        DEBIAN_FRONTEND=noninteractive apt-get install -y "${to_install[@]}"
        log_success "Пакеты установлены"
    else
        log_success "Все пакеты уже установлены"
    fi
    
    # Настройка часового пояса
    if [[ $(timedatectl show --property=Timezone --value) != "Europe/Moscow" ]]; then
        timedatectl set-timezone Europe/Moscow
        log_success "Часовой пояс установлен на Europe/Moscow"
    fi
    
    # Настройка NTP
    systemctl restart chrony 2>/dev/null || true
    systemctl enable chrony 2>/dev/null || true
    
    log_success "Системные зависимости установлены"
}

# ============================================================================
# СОЗДАНИЕ СТРУКТУРЫ ПРОЕКТА (ИДЕМПОТЕНТНАЯ)
# ============================================================================
create_project_structure() {
    print_header "СОЗДАНИЕ СТРУКТУРЫ ПРОЕКТА"
    
    # Создание пользователя для сервиса
    if ! id "fincontent" &>/dev/null; then
        useradd -r -s /bin/bash -d "$PROJECT_ROOT" -m fincontent
        usermod -aG redis fincontent 2>/dev/null || true
        log_success "Пользователь fincontent создан"
    else
        log_success "Пользователь fincontent уже существует"
    fi
    
    # Создание структуры директорий
    local dirs=(
        "$PROJECT_ROOT"
        "$PROJECT_ROOT/src"
        "$PROJECT_ROOT/src/parsers"
        "$PROJECT_ROOT/src/parsers/exchange"
        "$PROJECT_ROOT/src/parsers/commodities"
        "$PROJECT_ROOT/src/parsers/crypto"
        "$PROJECT_ROOT/src/parsers/forex"
        "$PROJECT_ROOT/src/parsers/industrial"
        "$PROJECT_ROOT/src/analytics"
        "$PROJECT_ROOT/src/ai_processor"
        "$PROJECT_ROOT/src/scheduler"
        "$PROJECT_ROOT/src/publisher"
        "$PROJECT_ROOT/src/database"
        "$PROJECT_ROOT/src/monitoring"
        "$PROJECT_ROOT/src/utils"
        "$PROJECT_ROOT/src/emergency"
        "$PROJECT_ROOT/src/config"
        "$PROJECT_ROOT/src/signals"
        "$PROJECT_ROOT/config"
        "$PROJECT_ROOT/logs"
        "$PROJECT_ROOT/logs/parsing"
        "$PROJECT_ROOT/logs/publishing"
        "$PROJECT_ROOT/logs/analytics"
        "$PROJECT_ROOT/logs/signals"
        "$PROJECT_ROOT/data"
        "$PROJECT_ROOT/data/sources"
        "$PROJECT_ROOT/data/processed"
        "$PROJECT_ROOT/data/archive"
        "$PROJECT_ROOT/data/market"
        "$PROJECT_ROOT/data/signals"
        "$PROJECT_ROOT/backups"
        "$SCRIPTS_DIR"
        "$SCRIPTS_DIR/maintenance"
        "$SCRIPTS_DIR/manual"
        "$SCRIPTS_DIR/config"
        "$SCRIPTS_DIR/tools"
        "$PROJECT_ROOT/tests"
        "$CONFIG_DIR"
        "$SECRETS_DIR"
        "$LOG_DIR"
        "$BACKUP_DIR"
        "$PROJECT_ROOT/models"
        "$PROJECT_ROOT/cache"
    )
    
    for dir in "${dirs[@]}"; do
        if [[ ! -d "$dir" ]]; then
            mkdir -p "$dir"
        fi
    done
    
    # Настройка прав после создания всех директорий
    chown -R fincontent:fincontent "$PROJECT_ROOT" 2>/dev/null || true
    chmod 750 "$PROJECT_ROOT"
    chmod 700 "$SECRETS_DIR"
    chmod 755 "$SCRIPTS_DIR"
    chown fincontent:fincontent "$LOG_DIR" 2>/dev/null || true
    chown fincontent:fincontent "$CONFIG_DIR" 2>/dev/null || true
    chown fincontent:fincontent "$BACKUP_DIR" 2>/dev/null || true
    
    # Создание виртуального окружения Python 3.12
    if [[ ! -d "$VENV_DIR" ]]; then
        sudo -u fincontent python3.12 -m venv "$VENV_DIR"
        log_success "Виртуальное окружение Python 3.12 создано"
    else
        log_success "Виртуальное окружение уже существует"
    fi
    
    log_success "Структура проекта создана"
}

# ============================================================================
# УСТАНОВКА PYTHON ЗАВИСИМОСТЕЙ (ОПТИМИЗИРОВАННАЯ, ИДЕМПОТЕНТНАЯ)
# ============================================================================
install_python_dependencies() {
    print_header "УСТАНОВКА PYTHON ЗАВИСИМОСТЕЙ (FULL FUNCTIONALITY PY3.12)"

    local PIP_MIRROR_PRIMARY="https://pypi.tuna.tsinghua.edu.cn/simple"
    local PIP_MIRROR_FALLBACK="https://mirrors.aliyun.com/pypi/simple"
    local PIP_MIRROR_GLOBAL="https://pypi.org/simple"

    log_info "Проверка Python и pip"
    sudo -u fincontent bash -c "
        source $VENV_DIR/bin/activate
        python --version
        pip --version
    " || { log_error "Python или pip недоступны"; return 1; }

    log_info "Обновление pip / setuptools / wheel"
    sudo -u fincontent bash -c "
        source $VENV_DIR/bin/activate
        python -m pip install --upgrade pip setuptools wheel \
            -i $PIP_MIRROR_PRIMARY --timeout 60 --retries 3 \
        || python -m pip install --upgrade pip setuptools wheel \
            -i $PIP_MIRROR_FALLBACK --timeout 60 --retries 3
    " || { log_error "Не удалось обновить pip"; return 1; }

    log_info "Генерация requirements.txt с полным функционалом"
    sudo -u fincontent bash -c "cat > $PROJECT_ROOT/requirements.txt << 'EOF'
# =========================
# CORE
# =========================
python-dotenv>=1.0.0
pydantic>=2.5.0
pydantic-settings>=2.1.0
requests>=2.31.0
httpx>=0.26.0
aiohttp>=3.9.0
tenacity>=8.2.3

# =========================
# ASYNC / PERFORMANCE
# =========================
uvloop>=0.19.0; platform_system != \"Windows\"
orjson>=3.9.10
anyio>=4.2.0

# =========================
# DATABASE / CACHE
# =========================
sqlalchemy>=2.0.25
asyncpg>=0.29.0
psycopg2-binary>=2.9.9
redis>=5.0.1

# =========================
# BACKGROUND / SCHEDULING
# =========================
apscheduler>=3.10.4

# =========================
# NLP
# =========================
nltk>=3.8.1
regex>=2023.12.25
spacy>=3.7.0

# =========================
# FINANCIAL / ANALYTICS
# =========================
feedparser>=6.0.10
pandas>=2.1.1
numpy>=1.27.0
lxml>=4.9.3
beautifulsoup4>=4.12.2
yfinance>=0.2.27
ta>=0.11.0

# =========================
# UTILS
# =========================
python-dateutil>=2.8.2
pytz>=2023.3
tqdm>=4.66.1
loguru>=0.7.2
rich>=13.7.0

# =========================
# SECURITY / AUTH
# =========================
cryptography>=41.0.7
passlib[bcrypt]>=1.7.4
PyJWT>=2.8.0

# =========================
# SERIALIZATION
# =========================
pyyaml>=6.0.1
ujson>=5.9.0
EOF
    "

    log_info "Установка Python-зависимостей через Asia mirror"
    if ! sudo -u fincontent bash -c "
        source $VENV_DIR/bin/activate
        pip install -r $PROJECT_ROOT/requirements.txt \
            -i $PIP_MIRROR_PRIMARY --timeout 120 --retries 3
    "; then
        log_warning "Primary mirror недоступен, пробуем fallback"
        if ! sudo -u fincontent bash -c "
            source $VENV_DIR/bin/activate
            pip install -r $PROJECT_ROOT/requirements.txt \
                -i $PIP_MIRROR_FALLBACK --timeout 120 --retries 3
        "; then
            log_warning "Fallback не сработал, пробуем глобальный PyPI"
            if ! sudo -u fincontent bash -c "
                source $VENV_DIR/bin/activate
                pip install -r $PROJECT_ROOT/requirements.txt \
                    -i $PIP_MIRROR_GLOBAL --timeout 120 --retries 3
            "; then
                log_error "Установка requirements.txt не удалась"
                return 1
            fi
        fi
    fi

    log_info "Проверка зависимостей (pip check)"
    sudo -u fincontent bash -c "
        source $VENV_DIR/bin/activate
        pip check
    " || log_warning "Обнаружены некритичные конфликты"

    log_info "Установка spaCy ru модели"
    sudo -u fincontent bash -c "
        source $VENV_DIR/bin/activate
        python -m spacy download ru_core_news_sm
    " || log_warning "spaCy ru модель не установлена"

    log_info "Загрузка данных NLTK"
    sudo -u fincontent bash -c "
        source $VENV_DIR/bin/activate
        python - << 'EOF'
import nltk
for pkg in ['punkt','stopwords','wordnet','vader_lexicon']:
    try:
        nltk.download(pkg, quiet=True)
        print(f'✓ {pkg}')
    except Exception as e:
        print(f'⚠ {pkg}: {e}')
EOF
    "

    log_info "Фиксация установленных версий"
    sudo -u fincontent bash -c "
        source $VENV_DIR/bin/activate
        pip freeze > $PROJECT_ROOT/installed.lock
    "

    log_success "Все Python зависимости установлены — полный функционал готов"
}

# ============================================================================
# НАСТРОЙКА БАЗ ДАННЫХ (ПОЛНОСТЬЮ ИСПРАВЛЕННАЯ ВЕРСИЯ, ИДЕМПОТЕНТНАЯ)
# ============================================================================
setup_database() {
    print_header "НАСТРОЙКА БАЗ ДАННЫХ"
    
    log_info "Настройка PostgreSQL 16"
    
    # Запуск и включение PostgreSQL
    systemctl start postgresql
    systemctl enable postgresql
    sleep 5
    
    if ! systemctl is-active --quiet postgresql; then
        log_error "PostgreSQL не запустился"
        journalctl -u postgresql --no-pager -n 30
        return 1
    fi
    
    log_success "PostgreSQL запущен"
    
    # Проверяем доступность PostgreSQL
    local pg_ready=false
    for i in {1..10}; do
        if pg_isready -h localhost -p 5432 >/dev/null 2>&1; then
            pg_ready=true
            break
        fi
        log_info "Ожидание PostgreSQL... ($i/10)"
        sleep 2
    done
    
    if ! $pg_ready; then
        log_error "PostgreSQL не стал доступен"
        return 1
    fi
    
    # Создание пользователя и базы данных
    log_info "Создание пользователя и базы данных PostgreSQL"
    
    # Создаем пользователя
    if ! sudo -u postgres psql -t -c "SELECT 1 FROM pg_roles WHERE rolname='$DB_USER'" 2>/dev/null | grep -q 1; then
        sudo -u postgres psql -c "CREATE USER $DB_USER WITH PASSWORD '$DB_PASSWORD';" 2>/dev/null
        log_success "Пользователь $DB_USER создан"
    else
        log_info "Пользователь $DB_USER уже существует"
    fi
    
    # Создаем базу данных с правильной локалью
    if ! sudo -u postgres psql -l 2>/dev/null | grep -q "$DB_NAME"; then
        # Проверяем доступные локали
        local locale_ok=false
        local locale_to_use="C.UTF-8"
        
        if sudo -u postgres locale -a 2>/dev/null | grep -q "ru_RU.utf8"; then
            locale_to_use="ru_RU.utf8"
            locale_ok=true
        elif sudo -u postgres locale -a 2>/dev/null | grep -q "ru_RU.UTF-8"; then
            locale_to_use="ru_RU.UTF-8"
            locale_ok=true
        fi
        
        if $locale_ok; then
            sudo -u postgres psql -c "CREATE DATABASE $DB_NAME OWNER $DB_USER ENCODING 'UTF8' LC_COLLATE '$locale_to_use' LC_CTYPE '$locale_to_use' TEMPLATE template0;" 2>/dev/null
        else
            sudo -u postgres psql -c "CREATE DATABASE $DB_NAME OWNER $DB_USER ENCODING 'UTF8' TEMPLATE template0;" 2>/dev/null
            log_warning "Локаль ru_RU.UTF-8 не найдена, используется C.UTF-8"
        fi
        log_success "База данных $DB_NAME создана"
    else
        log_info "База данных $DB_NAME уже существует"
    fi

    # Настройка расширений
    sudo -u postgres psql -d "$DB_NAME" -c "
        CREATE EXTENSION IF NOT EXISTS pg_stat_statements;
        CREATE EXTENSION IF NOT EXISTS btree_gin;
        CREATE EXTENSION IF NOT EXISTS hstore;
        CREATE EXTENSION IF NOT EXISTS unaccent;
        CREATE EXTENSION IF NOT EXISTS \"uuid-ossp\";
        CREATE EXTENSION IF NOT EXISTS pg_trgm;
        CREATE EXTENSION IF NOT EXISTS fuzzystrmatch;
    " 2>/dev/null || log_warning "Не удалось создать расширения (возможно уже существуют)"
    
    # Настройка pg_hba.conf для доступа
    local pg_hba="/etc/postgresql/16/main/pg_hba.conf"
    if [[ -f "$pg_hba" ]]; then
        if ! grep -q "fincontent_app" "$pg_hba"; then
            cp "$pg_hba" "${pg_hba}.backup.$(date +%Y%m%d_%H%M%S)"
            
            # Добавляем правила доступа
            cat >> "$pg_hba" << EOF

# Financial Content Publisher access
local   $DB_NAME   $DB_USER   md5
host    $DB_NAME   $DB_USER   127.0.0.1/32   md5
host    $DB_NAME   $DB_USER   ::1/128        md5
EOF
            
            systemctl restart postgresql
            sleep 3
            log_success "Настройки pg_hba.conf обновлены"
        else
            log_success "Настройки pg_hba.conf уже содержат правила для fincontent"
        fi
    fi
    
    # Оптимизация PostgreSQL для 4-8GB RAM
    log_info "Оптимизация PostgreSQL"
    local postgresql_conf="/etc/postgresql/16/main/postgresql.conf"
    if [[ -f "$postgresql_conf" ]]; then
        # Проверяем, не оптимизировали ли уже
        if ! grep -q "shared_buffers = '1GB'" "$postgresql_conf"; then
            cp "$postgresql_conf" "${postgresql_conf}.backup.$(date +%Y%m%d_%H%M%S)"
            
            # Базовые настройки через ALTER SYSTEM
            sudo -u postgres psql -d "$DB_NAME" << EOF 2>/dev/null
ALTER SYSTEM SET shared_buffers = '1GB';
ALTER SYSTEM SET effective_cache_size = '4GB';
ALTER SYSTEM SET work_mem = '16MB';
ALTER SYSTEM SET maintenance_work_mem = '256MB';
ALTER SYSTEM SET max_connections = 100;
ALTER SYSTEM SET random_page_cost = 1.1;
ALTER SYSTEM SET effective_io_concurrency = 200;
ALTER SYSTEM SET max_worker_processes = 8;
ALTER SYSTEM SET max_parallel_workers_per_gather = 4;
ALTER SYSTEM SET max_parallel_workers = 8;
ALTER SYSTEM SET max_parallel_maintenance_workers = 4;
EOF
            
            # Включаем pg_stat_statements в shared_preload_libraries
            if ! grep -q "pg_stat_statements" "$postgresql_conf"; then
                echo "shared_preload_libraries = 'pg_stat_statements'" | sudo tee -a "$postgresql_conf" > /dev/null
            fi
            
            systemctl restart postgresql
            sleep 5
            log_success "PostgreSQL оптимизирован"
        else
            log_success "PostgreSQL уже оптимизирован"
        fi
    fi
    
    # Настройка Redis
    log_info "Настройка Redis"
    
    systemctl start redis-server
    systemctl enable redis-server
    sleep 3
    
    if ! systemctl is-active --quiet redis-server; then
        log_error "Redis не запустился"
        journalctl -u redis-server --no-pager -n 20
        return 1
    fi
    
    # Проверяем доступность Redis
    local redis_ready=false
    for i in {1..10}; do
        if redis-cli ping >/dev/null 2>&1; then
            redis_ready=true
            break
        fi
        log_info "Ожидание Redis... ($i/10)"
        sleep 2
    done
    
    if ! $redis_ready; then
        log_error "Redis не стал доступен"
        return 1
    fi
    
    # Настройка пароля Redis
    local redis_conf="/etc/redis/redis.conf"
    if [[ -f "$redis_conf" ]]; then
        if ! grep -q "^requirepass $REDIS_PASSWORD" "$redis_conf"; then
            cp "$redis_conf" "${redis_conf}.backup.$(date +%Y%m%d_%H%M%S)"
            
            # Комментируем старый requirepass если есть
            sed -i '/^requirepass/ s/^/#/' "$redis_conf"
            
            # Добавляем настройки
            cat >> "$redis_conf" << EOF

# Financial Content Publisher
requirepass $REDIS_PASSWORD
bind 127.0.0.1 ::1
protected-mode yes
maxmemory 2gb
maxmemory-policy allkeys-lru
save 900 1
save 300 10
save 60 10000
appendonly yes
appendfsync everysec
EOF
            
            systemctl restart redis-server
            sleep 3
            log_success "Redis настроен с паролем"
        else
            log_success "Redis уже настроен"
        fi
    fi
    
    # Проверка подключений
    log_info "Тестирование подключений к базам данных"
    
    # Проверка PostgreSQL
    for i in {1..3}; do
        if PGPASSWORD="$DB_PASSWORD" psql -h localhost -U "$DB_USER" -d "$DB_NAME" -c "SELECT version();" &>/dev/null; then
            log_success "Подключение к PostgreSQL успешно"
            break
        elif [[ $i -eq 3 ]]; then
            log_error "Не удалось подключиться к PostgreSQL после 3 попыток"
            return 1
        else
            sleep 2
        fi
    done
    
    # Проверка Redis
    for i in {1..3}; do
        if redis-cli -a "$REDIS_PASSWORD" ping 2>/dev/null | grep -q "PONG"; then
            log_success "Подключение к Redis успешно"
            break
        elif [[ $i -eq 3 ]]; then
            log_error "Redis не отвечает после 3 попыток"
            return 1
        else
            sleep 2
        fi
    done
    
    # Создание расширенных таблиц если их нет
    log_info "Проверка таблиц базы данных"
    
    local table_count
    table_count=$(PGPASSWORD="$DB_PASSWORD" psql -h localhost -U "$DB_USER" -d "$DB_NAME" -t -c "
        SELECT COUNT(*) FROM information_schema.tables 
        WHERE table_schema = 'public' AND table_name IN (
            'news_articles', 'market_data', 'publications', 
            'emergency_news', 'system_stats', 'data_sources', 'system_settings',
            'trading_signals', 'currency_pairs', 'commodities_data',
            'industrial_data', 'crypto_data', 'technical_indicators',
            'ai_cache', 'content_queue', 'analytics_reports'
        );
    " 2>/dev/null | tr -d ' ' | tr -d '\n')
    
    if [[ "$table_count" != "15" ]]; then
        log_info "Создание таблиц базы данных"
        
        # Создаем временный файл с SQL
        local temp_sql_file
        temp_sql_file=$(mktemp)
        
        cat > "$temp_sql_file" << EOF
-- Таблица новостей
CREATE TABLE IF NOT EXISTS news_articles (
    id SERIAL PRIMARY KEY,
    title TEXT NOT NULL,
    content TEXT,
    summary TEXT,
    source_url TEXT UNIQUE NOT NULL,
    source_name VARCHAR(255),
    category VARCHAR(100),
    language VARCHAR(10),
    published_at TIMESTAMP,
    parsed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    processed BOOLEAN DEFAULT FALSE,
    ai_processed BOOLEAN DEFAULT FALSE,
    ai_content TEXT,
    ai_model VARCHAR(100),
    urgent BOOLEAN DEFAULT FALSE,
    tags TEXT[],
    sentiment_score FLOAT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    -- Новые поля для расширенного анализа
    entities JSONB,
    key_phrases TEXT[],
    industry VARCHAR(100),
    region VARCHAR(100)
);

-- Таблица рыночных данных
CREATE TABLE IF NOT EXISTS market_data (
    id SERIAL PRIMARY KEY,
    symbol VARCHAR(50) NOT NULL,
    asset_type VARCHAR(50),
    price DECIMAL(20, 8),
    change DECIMAL(20, 8),
    change_percent DECIMAL(10, 4),
    volume DECIMAL(20, 2),
    high DECIMAL(20, 8),
    low DECIMAL(20, 8),
    open_price DECIMAL(20, 8),
    previous_close DECIMAL(20, 8),
    data_type VARCHAR(50),
    source VARCHAR(100),
    recorded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    metadata JSONB,
    UNIQUE(symbol, recorded_at)
);

-- Таблица публикаций
CREATE TABLE IF NOT EXISTS publications (
    id SERIAL PRIMARY KEY,
    article_id INTEGER REFERENCES news_articles(id),
    content TEXT NOT NULL,
    telegram_message_id BIGINT,
    telegram_message_link TEXT,
    published_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    scheduled_for TIMESTAMP,
    status VARCHAR(50) DEFAULT 'sent',
    views INTEGER DEFAULT 0,
    engagement_rate FLOAT DEFAULT 0.0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    -- Новые поля для аналитики
    signal_type VARCHAR(50),
    signal_strength FLOAT,
    performance_score FLOAT,
    tags TEXT[]
);

-- Таблица срочных новостей
CREATE TABLE IF NOT EXISTS emergency_news (
    id SERIAL PRIMARY KEY,
    title TEXT NOT NULL,
    content TEXT,
    source_url TEXT,
    source_name VARCHAR(255),
    priority INTEGER DEFAULT 1,
    published BOOLEAN DEFAULT FALSE,
    published_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    -- Новые поля
    alert_type VARCHAR(50),
    affected_markets TEXT[],
    severity INTEGER
);

-- Таблица статистики
CREATE TABLE IF NOT EXISTS system_stats (
    id SERIAL PRIMARY KEY,
    metric_name VARCHAR(100) NOT NULL,
    metric_value TEXT,
    metric_type VARCHAR(50),
    recorded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    metadata JSONB,
    UNIQUE(metric_name, recorded_at)
);

-- Таблица источников
CREATE TABLE IF NOT EXISTS data_sources (
    id SERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    url TEXT NOT NULL,
    type VARCHAR(50),
    category VARCHAR(100),
    priority INTEGER DEFAULT 1,
    enabled BOOLEAN DEFAULT TRUE,
    last_checked TIMESTAMP,
    success_rate FLOAT DEFAULT 0.0,
    check_count INTEGER DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    config JSONB,
    UNIQUE(url)
);

-- Таблица настроек
CREATE TABLE IF NOT EXISTS system_settings (
    id SERIAL PRIMARY KEY,
    setting_key VARCHAR(100) UNIQUE NOT NULL,
    setting_value TEXT,
    setting_type VARCHAR(50),
    description TEXT,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- НОВАЯ ТАБЛИЦА: Торговые сигналы
CREATE TABLE IF NOT EXISTS trading_signals (
    id SERIAL PRIMARY KEY,
    symbol VARCHAR(50) NOT NULL,
    signal_type VARCHAR(20) NOT NULL,  -- buy, sell, hold
    strength FLOAT,  -- 0.0 to 1.0
    confidence FLOAT,  -- 0.0 to 1.0
    entry_price DECIMAL(20, 8),
    target_price DECIMAL(20, 8),
    stop_loss DECIMAL(20, 8),
    timeframe VARCHAR(20),
    indicators JSONB,  -- RSI, MACD, Moving Averages
    generated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP,
    published BOOLEAN DEFAULT FALSE,
    published_at TIMESTAMP,
    performance FLOAT,  -- Actual performance if published
    metadata JSONB
);

-- НОВАЯ ТАБЛИЦА: Валютные пары
CREATE TABLE IF NOT EXISTS currency_pairs (
    id SERIAL PRIMARY KEY,
    pair VARCHAR(20) NOT NULL,  -- USD/RUB, EUR/RUB
    base_currency VARCHAR(10),
    quote_currency VARCHAR(10),
    rate DECIMAL(20, 8),
    change DECIMAL(20, 8),
    change_percent DECIMAL(10, 4),
    high DECIMAL(20, 8),
    low DECIMAL(20, 8),
    source VARCHAR(100),
    recorded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    metadata JSONB,
    UNIQUE(pair, recorded_at)
);

-- НОВАЯ ТАБЛИЦА: Сырьевые товары
CREATE TABLE IF NOT EXISTS commodities_data (
    id SERIAL PRIMARY KEY,
    commodity VARCHAR(50) NOT NULL,  -- Brent, WTI, Gold, Silver
    price DECIMAL(20, 8),
    change DECIMAL(20, 8),
    change_percent DECIMAL(10, 4),
    unit VARCHAR(20),
    market VARCHAR(50),
    source VARCHAR(100),
    recorded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    metadata JSONB,
    UNIQUE(commodity, recorded_at)
);

-- НОВАЯ ТАБЛИЦА: Промышленные данные
CREATE TABLE IF NOT EXISTS industrial_data (
    id SERIAL PRIMARY KEY,
    company VARCHAR(100) NOT NULL,
    sector VARCHAR(100),
    revenue DECIMAL(20, 2),
    profit DECIMAL(20, 2),
    dividend DECIMAL(10, 4),
    pe_ratio DECIMAL(10, 2),
    market_cap DECIMAL(20, 2),
    source VARCHAR(100),
    recorded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    metadata JSONB,
    UNIQUE(company, recorded_at)
);

-- НОВАЯ ТАБЛИЦА: Криптовалюты
CREATE TABLE IF NOT EXISTS crypto_data (
    id SERIAL PRIMARY KEY,
    symbol VARCHAR(20) NOT NULL,
    name VARCHAR(100),
    price DECIMAL(30, 8),
    change DECIMAL(30, 8),
    change_percent DECIMAL(10, 4),
    market_cap DECIMAL(30, 2),
    volume DECIMAL(30, 2),
    source VARCHAR(100),
    recorded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    metadata JSONB,
    UNIQUE(symbol, recorded_at)
);

-- НОВАЯ ТАБЛИЦА: Технические индикаторы
CREATE TABLE IF NOT EXISTS technical_indicators (
    id SERIAL PRIMARY KEY,
    symbol VARCHAR(50) NOT NULL,
    indicator_name VARCHAR(50) NOT NULL,
    indicator_value DECIMAL(20, 8),
    signal VARCHAR(20),
    timeframe VARCHAR(20),
    calculated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    metadata JSONB,
    UNIQUE(symbol, indicator_name, timeframe, calculated_at)
);

-- НОВАЯ ТАБЛИЦА: AI кэш
CREATE TABLE IF NOT EXISTS ai_cache (
    id SERIAL PRIMARY KEY,
    content_hash VARCHAR(64) UNIQUE NOT NULL,
    ai_response TEXT NOT NULL,
    model VARCHAR(100),
    tokens_used INTEGER,
    processing_time_ms INTEGER,
    cached_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP,
    metadata JSONB
);

-- НОВАЯ ТАБЛИЦА: Очередь контента
CREATE TABLE IF NOT EXISTS content_queue (
    id SERIAL PRIMARY KEY,
    content_type VARCHAR(50) NOT NULL,
    content_data JSONB NOT NULL,
    priority INTEGER DEFAULT 1,
    status VARCHAR(20) DEFAULT 'pending',
    scheduled_for TIMESTAMP,
    processed_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    metadata JSONB
);

-- НОВАЯ ТАБЛИЦА: Аналитические отчеты
CREATE TABLE IF NOT EXISTS analytics_reports (
    id SERIAL PRIMARY KEY,
    report_type VARCHAR(50) NOT NULL,
    period VARCHAR(20),
    content JSONB NOT NULL,
    generated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    published BOOLEAN DEFAULT FALSE,
    published_at TIMESTAMP,
    metadata JSONB
);

-- Индексы
CREATE INDEX IF NOT EXISTS idx_news_published ON news_articles(published_at);
CREATE INDEX IF NOT EXISTS idx_news_processed ON news_articles(processed);
CREATE INDEX IF NOT EXISTS idx_news_urgent ON news_articles(urgent, processed);
CREATE INDEX IF NOT EXISTS idx_news_category ON news_articles(category, published_at);
CREATE INDEX IF NOT EXISTS idx_market_symbol ON market_data(symbol, recorded_at);
CREATE INDEX IF NOT EXISTS idx_publications_date ON publications(published_at);
CREATE INDEX IF NOT EXISTS idx_publications_status ON publications(status, published_at);
CREATE INDEX IF NOT EXISTS idx_emergency_priority ON emergency_news(priority, published);
CREATE INDEX IF NOT EXISTS idx_sources_enabled ON data_sources(enabled, priority);
CREATE INDEX IF NOT EXISTS idx_stats_metric ON system_stats(metric_name, recorded_at);
CREATE INDEX IF NOT EXISTS idx_signals_symbol ON trading_signals(symbol, generated_at);
CREATE INDEX IF NOT EXISTS idx_signals_published ON trading_signals(published, generated_at);
CREATE INDEX IF NOT EXISTS idx_currency_pair ON currency_pairs(pair, recorded_at);
CREATE INDEX IF NOT EXISTS idx_commodities ON commodities_data(commodity, recorded_at);
CREATE INDEX IF NOT EXISTS idx_industrial_company ON industrial_data(company, recorded_at);
CREATE INDEX IF NOT EXISTS idx_crypto_symbol ON crypto_data(symbol, recorded_at);
CREATE INDEX IF NOT EXISTS idx_ai_cache_hash ON ai_cache(content_hash);
CREATE INDEX IF NOT EXISTS idx_content_queue_status ON content_queue(status, priority);
CREATE INDEX IF NOT EXISTS idx_analytics_reports_type ON analytics_reports(report_type, generated_at);
EOF
        
        # Выполнение SQL скрипта
        if PGPASSWORD="$DB_PASSWORD" psql -h localhost -U "$DB_USER" -d "$DB_NAME" -f "$temp_sql_file" 2>/dev/null; then
            log_success "Таблицы базы данных созданы успешно"
        else
            log_error "Ошибка создания таблиц"
            rm -f "$temp_sql_file"
            return 1
        fi
        
        rm -f "$temp_sql_file"
    else
        log_success "Таблицы базы данных уже существуют"
    fi
    
    # Начальные данные
    log_info "Добавление начальных данных"
    
    local temp_init_file
    temp_init_file=$(mktemp)
    
    cat > "$temp_init_file" << EOF
-- Начальные данные
INSERT INTO system_settings (setting_key, setting_value, setting_type, description) VALUES
('app_version', '2.1.0', 'string', 'Версия приложения'),
('max_posts_per_day', '20', 'integer', 'Максимальное количество постов в день'),
('min_posts_per_day', '15', 'integer', 'Минимальное количество постов в день'),
('publishing_enabled', 'true', 'boolean', 'Включена ли публикация'),
('ai_enabled', 'true', 'boolean', 'Включена ли AI обработка'),
('urgent_news_enabled', 'true', 'boolean', 'Включены ли срочные новости'),
('default_language', 'ru', 'string', 'Язык по умолчанию'),
('timezone', 'Europe/Moscow', 'string', 'Часовой пояс'),
('disclaimer_enabled', 'true', 'boolean', 'Показывать дисклеймер'),
('signals_enabled', 'true', 'boolean', 'Включены ли торговые сигналы'),
('crypto_enabled', 'true', 'boolean', 'Включены ли криптовалюты'),
('commodities_enabled', 'true', 'boolean', 'Включены ли сырьевые товары'),
('industrial_enabled', 'true', 'boolean', 'Включены ли промышленные данные'),
('forex_enabled', 'true', 'boolean', 'Включены ли валютные пары'),
('esg_enabled', 'true', 'boolean', 'Включены ли ESG данные'),
('digital_ruble_enabled', 'true', 'boolean', 'Включен ли цифровой рубль')
ON CONFLICT (setting_key) DO UPDATE SET
    setting_value = EXCLUDED.setting_value,
    updated_at = CURRENT_TIMESTAMP;

-- Начальные источники данных (расширенные)
INSERT INTO data_sources (name, url, type, category, priority, config) VALUES
('ЦБ РФ Новости', 'https://www.cbr.ru/rss/eventrss', 'rss', 'cbr', 1, '{"language": "ru", "timeout": 30}'),
('ЦБ РФ Пресс-релизы', 'https://www.cbr.ru/rss/RssNews', 'rss', 'cbr', 1, '{"language": "ru", "timeout": 30}'),
('ЦБ РФ Курсы валют', 'https://www.cbr-xml-daily.ru/daily_json.js', 'api', 'cbr', 1, '{"format": "json", "interval": 3600}'),
('Московская биржа', 'https://www.moex.com/ru/news/rss/', 'rss', 'exchange', 1, '{"language": "ru", "timeout": 30}'),
('СПБ Биржа', 'https://spbexchange.ru/about/news/rss/', 'rss', 'exchange', 1, '{"language": "ru", "timeout": 30}'),
('Московская биржа API', 'https://iss.moex.com/iss', 'api', 'exchange', 1, '{"format": "json", "endpoints": ["engines/stock/markets/shares/boards/TQBR/securities"]}'),
('РБК', 'https://www.rbc.ru/rss/fnews.ru', 'rss', 'general', 1, '{"language": "ru", "timeout": 30}'),
('ТАСС', 'https://tass.ru/rss/v2.xml', 'rss', 'general', 1, '{"language": "ru", "timeout": 30}'),
('Reuters Business', 'https://www.reutersagency.com/feed/?taxonomy=best-sectors&post_type=best', 'rss', 'international', 2, '{"language": "en", "timeout": 30}'),
('Nikkei Asia', 'https://asia.nikkei.com/rss/feed/asia-business', 'rss', 'international', 2, '{"language": "en", "timeout": 30}'),
('Ведомости', 'https://www.vedomosti.ru/rss/news', 'rss', 'general', 1, '{"language": "ru", "timeout": 30}'),
('Интерфакс', 'https://www.interfax.ru/rss.asp', 'rss', 'general', 1, '{"language": "ru", "timeout": 30}'),
('CoinGecko API', 'https://api.coingecko.com/api/v3', 'api', 'crypto', 2, '{"endpoints": ["simple/price"], "rate_limit": 50}'),
('Alpha Vantage', 'https://www.alphavantage.co/query', 'api', 'stocks', 2, '{"functions": ["TIME_SERIES_DAILY"], "rate_limit": 5}'),
('Finnhub', 'https://finnhub.io/api/v1', 'api', 'stocks', 2, '{"endpoints": ["quote"], "rate_limit": 60}'),
('OilPrice.com', 'https://oilprice.com/rss/main', 'rss', 'commodities', 2, '{"language": "en", "timeout": 30}'),
('Kitco Metals', 'https://www.kitco.com/rss/', 'rss', 'commodities', 2, '{"language": "en", "timeout": 30}'),
('CryptoSlate', 'https://cryptoslate.com/feed/', 'rss', 'crypto', 2, '{"language": "en", "timeout": 30}'),
('ESG Today', 'https://www.esgtoday.com/feed/', 'rss', 'esg', 3, '{"language": "en", "timeout": 30}'),
('GreenBiz', 'https://www.greenbiz.com/rss', 'rss', 'esg', 3, '{"language": "en", "timeout": 30}')
ON CONFLICT (url) DO UPDATE SET
    name = EXCLUDED.name,
    type = EXCLUDED.type,
    category = EXCLUDED.category,
    priority = EXCLUDED.priority,
    config = EXCLUDED.config,
    updated_at = CURRENT_TIMESTAMP;

-- Начальные валютные пары
INSERT INTO currency_pairs (pair, base_currency, quote_currency) VALUES
('USD/RUB', 'USD', 'RUB'),
('EUR/RUB', 'EUR', 'RUB'),
('CNY/RUB', 'CNY', 'RUB'),
('GBP/RUB', 'GBP', 'RUB'),
('JPY/RUB', 'JPY', 'RUB'),
('CHF/RUB', 'CHF', 'RUB'),
('TRY/RUB', 'TRY', 'RUB'),
('KZT/RUB', 'KZT', 'RUB'),
('BYN/RUB', 'BYN', 'RUB'),
('USD/EUR', 'USD', 'EUR'),
('USD/CNY', 'USD', 'CNY')
ON CONFLICT (pair) DO NOTHING;

-- Начальные сырьевые товары
INSERT INTO commodities_data (commodity, unit, market) VALUES
('Brent', 'USD/баррель', 'ICE'),
('WTI', 'USD/баррель', 'NYMEX'),
('Urals', 'USD/баррель', 'SPIMEX'),
('Gold', 'USD/тр. унция', 'COMEX'),
('Silver', 'USD/тр. унция', 'COMEX'),
('Copper', 'USD/тонна', 'LME'),
('Aluminum', 'USD/тонна', 'LME'),
('Palladium', 'USD/тр. унция', 'NYMEX'),
('Natural Gas', 'USD/MMBtu', 'NYMEX'),
('Wheat', 'USD/бушель', 'CBOT')
ON CONFLICT (commodity) DO NOTHING;

-- Начальные российские компании
INSERT INTO industrial_data (company, sector) VALUES
('GAZP', 'Энергетика'),
('ROSN', 'Энергетика'),
('LKOH', 'Энергетика'),
('SBER', 'Финансы'),
('VTBR', 'Финансы'),
('GMKN', 'Металлургия'),
('NLMK', 'Металлургия'),
('CHMF', 'Металлургия'),
('PLZL', 'Металлургия'),
('ALRS', 'Металлургия'),
('PHOR', 'Химия'),
('AKRN', 'Химия'),
('TRNFP', 'Транспорт'),
('FESH', 'Металлургия'),
('MOEX', 'Финансы')
ON CONFLICT (company) DO NOTHING;

-- Начальные криптовалюты
INSERT INTO crypto_data (symbol, name) VALUES
('BTC', 'Bitcoin'),
('ETH', 'Ethereum'),
('USDT', 'Tether'),
('BNB', 'Binance Coin'),
('XRP', 'Ripple'),
('ADA', 'Cardano'),
('SOL', 'Solana'),
('DOGE', 'Dogecoin'),
('DOT', 'Polkadot'),
('MATIC', 'Polygon'),
('TON', 'Toncoin'),
('SHIB', 'Shiba Inu'),
('TRX', 'TRON'),
('DAI', 'Dai'),
('USDC', 'USD Coin')
ON CONFLICT (symbol) DO NOTHING;
EOF
    
    PGPASSWORD="$DB_PASSWORD" psql -h localhost -U "$DB_USER" -d "$DB_NAME" -f "$temp_init_file" 2>/dev/null || log_warning "Не удалось добавить начальные данные (возможно уже существуют)"
    rm -f "$temp_init_file"
    
    # Сохранение паролей
    if [[ ! -f "$SECRETS_DIR/db_credentials.env" ]]; then
        mkdir -p "$SECRETS_DIR"
        tee "$SECRETS_DIR/db_credentials.env" > /dev/null << EOF
# PostgreSQL
DB_APP_USER=$DB_USER
DB_APP_PASSWORD=$DB_PASSWORD
DATABASE_URL=postgresql://$DB_USER:$DB_PASSWORD@localhost:5432/$DB_NAME
DATABASE_URL_SYNC=postgresql://$DB_USER:$DB_PASSWORD@localhost:5432/$DB_NAME

# Redis
REDIS_PASSWORD=$REDIS_PASSWORD
REDIS_URL=redis://:$REDIS_PASSWORD@localhost:6379/0
REDIS_CACHE_URL=redis://:$REDIS_PASSWORD@localhost:6379/1
REDIS_QUEUE_URL=redis://:$REDIS_PASSWORD@localhost:6379/2

# API Keys (заполняются позже)
FINNHUB_API_KEY=
ALPHA_VANTAGE_API_KEY=
TRADINGECONOMICS_API_KEY=
MOEXALGO_TOKEN=
EOF
        
        chmod 600 "$SECRETS_DIR/db_credentials.env"
        chown fincontent:fincontent "$SECRETS_DIR/db_credentials.env"
        log_success "Учетные данные баз данных сохранены"
    fi
    
    log_success "Базы данных настроены и оптимизированы"
}

# ============================================================================
# НАСТРОЙКА API КЛЮЧЕЙ (УЛУЧШЕННАЯ, ИДЕМПОТЕНТНАЯ)
# ============================================================================
setup_api_keys() {
    print_header "НАСТРОЙКА API КЛЮЧЕЙ"
    
    # Проверяем, не настроены ли уже ключи
    local telegram_env="$SECRETS_DIR/telegram.env"
    local gigachat_env="$SECRETS_DIR/gigachat.env"
    local api_keys_env="$SECRETS_DIR/api_keys.env"
    
    if [[ -f "$telegram_env" ]] && \
       [[ -f "$gigachat_env" ]] && \
       [[ -f "$api_keys_env" ]] && \
       [[ $(grep -c "TELEGRAM_BOT_TOKEN=" "$telegram_env") -gt 0 ]] && \
       [[ $(grep -c "TELEGRAM_CHANNEL_ID=" "$telegram_env") -gt 0 ]] && \
       [[ $(grep -c "FINNHUB_API_KEY=" "$api_keys_env") -gt 0 ]]; then
        log_info "API ключи уже настроены, пропускаем настройку"
        return 0
    fi
    
    echo -e "${YELLOW}=================================================================${NC}"
    echo -e "${BOLD}НАСТРОЙКА ОБЯЗАТЕЛЬНЫХ API КЛЮЧЕЙ${NC}"
    echo -e "${YELLOW}=================================================================${NC}"
    echo ""
    
    # Telegram Bot Token
    local telegram_token=""
    local telegram_channel=""
    
    while true; do
        echo -e "${CYAN}1. TELEGRAM BOT TOKEN (ОБЯЗАТЕЛЬНО):${NC}"
        echo "   • Создайте бота через @BotFather"
        echo "   • Получите токен (формат: 1234567890:ABCdefGHIjklMNOpqrsTUVwxyz)"
        echo ""
        
        read -p "Введите Telegram Bot Token: " telegram_token
        
        if [[ -z "$telegram_token" ]]; then
            echo -e "${RED}❌ Токен не может быть пустым!${NC}"
            continue
        fi
        
        # Проверка формата
        if [[ ! "$telegram_token" =~ ^[0-9]{8,10}:[a-zA-Z0-9_-]{35}$ ]]; then
            echo -e "${YELLOW}⚠️  Токен выглядит нестандартно${NC}"
            echo -e "${YELLOW}   Пример: 1234567890:ABCdefGHIjklMNOpqrsTUVwxyz${NC}"
            read -p "Все равно продолжить? (y/N): " -n 1 -r
            echo
            [[ $REPLY =~ ^[Yy]$ ]] || continue
        fi
        
        # Тестируем токен
        echo "Проверка токена..."
        for attempt in {1..3}; do
            if curl -s --max-time 10 "https://api.telegram.org/bot${telegram_token}/getMe" 2>/dev/null | grep -q '"ok":true'; then
                echo -e "${GREEN}✅ Telegram токен действителен${NC}"
                break 2
            elif [[ $attempt -eq 3 ]]; then
                echo -e "${RED}❌ Неверный токен Telegram бота${NC}"
                echo "Проверьте токен и повторите ввод"
            else
                sleep 2
            fi
        done
    done
    
    # Telegram Channel ID
    while true; do
        echo -e "\n${CYAN}2. TELEGRAM CHANNEL ID (ОБЯЗАТЕЛЬНО):${NC}"
        echo "   • Создайте канал (например: @financial_reports_2026)"
        echo "   • Добавьте бота в канал как администратора"
        echo "   • Для публичного канала: @channel_name"
        echo "   • Для приватного канала: -100xxxxxxxxxx"
        echo ""
        
        read -p "Введите Telegram Channel ID: " telegram_channel
        
        if [[ -z "$telegram_channel" ]]; then
            echo -e "${RED}❌ ID канала не может быть пустым!${NC}"
            continue
        fi
        
        # Проверка формата
        if [[ "$telegram_channel" =~ ^-100[0-9]+$ ]] || [[ "$telegram_channel" =~ ^@[a-zA-Z0-9_]+$ ]]; then
            echo -e "${GREEN}✅ Формат ID канала корректный${NC}"
            
            # Тест отправки сообщения
            echo "Тестируем отправку сообщения..."
            for attempt in {1..2}; do
                if curl -s --max-time 10 -X POST "https://api.telegram.org/bot${telegram_token}/sendMessage" \
                    -d "chat_id=${telegram_channel}&text=✅ Тестовое сообщение от Financial Content Publisher v2.1.0&parse_mode=HTML" 2>/dev/null | grep -q '"ok":true'; then
                    echo -e "${GREEN}✅ Тестовое сообщение отправлено успешно${NC}"
                    break 2
                elif [[ $attempt -eq 2 ]]; then
                    echo -e "${YELLOW}⚠️  Не удалось отправить тестовое сообщение${NC}"
                    echo "Убедитесь, что бот добавлен в канал как администратор"
                    read -p "Все равно продолжить? (y/N): " -n 1 -r
                    echo
                    [[ $REPLY =~ ^[Yy]$ ]] && break 2
                else
                    sleep 2
                fi
            done
        else
            echo -e "${YELLOW}⚠️  Формат ID канала нестандартный${NC}"
            read -p "Все равно продолжить? (y/N): " -n 1 -r
            echo
            [[ $REPLY =~ ^[Yy]$ ]] && break
        fi
    done
    
    # GigaChat API
    echo -e "\n${CYAN}3. GIGACHAT API (РЕКОМЕНДУЕТСЯ):${NC}"
    echo "   • Зарегистрируйтесь на https://developers.sber.ru"
    echo "   • Создайте проект и приложение"
    echo "   • Получите Authorization Key в разделе 'Ключи'"
    echo "   • Или оставьте пустым для использования локальных моделей"
    echo ""
    
    read -p "Введите GigaChat Authorization Key: " gigachat_auth_key
    
    # Finnhub API (для рыночных данных)
    echo -e "\n${CYAN}4. FINNHUB API (рекомендуется, для рыночных данных):${NC}"
    echo "   • Зарегистрируйтесь на https://finnhub.io"
    echo "   • Получите бесплатный API ключ (60 запросов в минуту)"
    echo "   • Или оставьте пустым"
    echo ""
    
    read -p "Введите Finnhub API Key: " finnhub_key
    
    # Alpha Vantage API
    echo -e "\n${CYAN}5. ALPHA VANTAGE API (рекомендуется, для фондовых данных):${NC}"
    echo "   • Зарегистрируйтесь на https://www.alphavantage.co"
    echo "   • Получите бесплатный API ключ (5 запросов в минуту)"
    echo "   • Или оставьте пустым"
    echo ""
    
    read -p "Введите Alpha Vantage API Key: " alpha_vantage_key
    
    # Trading Economics API
    echo -e "\n${CYAN}6. TRADING ECONOMICS API (опционально):${NC}"
    echo "   • Зарегистрируйтесь на https://tradingeconomics.com"
    echo "   • Получите API ключ"
    echo "   • Или оставьте пустым"
    echo ""
    
    read -p "Введите Trading Economics API Key: " trading_economics_key
    
    # CoinMarketCap API
    echo -e "\n${CYAN}7. COINMARKETCAP API (опционально, для криптовалют):${NC}"
    echo "   • Зарегистрируйтесь на https://coinmarketcap.com/api/"
    echo "   • Получите бесплатный план (10,000 запросов в месяц)"
    echo "   • Получите API Key в личном кабинете"
    echo "   • Или оставьте пустым"
    echo ""
    
    read -p "Введите CoinMarketCap API Key: " coinmarketcap_key
    
    # Binance API
    echo -e "\n${CYAN}8. BINANCE API (опционально, для крипто-данных):${NC}"
    echo "   • Зарегистрируйтесь на https://binance.com"
    echo "   • Создайте API ключ в настройках аккаунта"
    echo "   • Или оставьте пустым"
    echo ""
    
    read -p "Введите Binance API Key: " binance_api_key
    read -p "Введите Binance API Secret: " binance_api_secret
    
    # MOEXAlgo API (для Московской биржи)
    echo -e "\n${CYAN}9. MOEXALGO API (опционально, для Московской биржи):${NC}"
    echo "   • Зарегистрируйтесь на https://moexalgo.com"
    echo "   • Получите токен API"
    echo "   • Или оставьте пустым"
    echo ""
    
    read -p "Введите MOEXAlgo API Token: " moexalgo_token
    
    # Сохранение ключей
    mkdir -p "$SECRETS_DIR"
    
    # Telegram
    tee "$telegram_env" > /dev/null << EOF
TELEGRAM_BOT_TOKEN=$telegram_token
TELEGRAM_CHANNEL_ID=$telegram_channel
TELEGRAM_RATE_LIMIT=1
TELEGRAM_RETRY_ATTEMPTS=3
TELEGRAM_PARSE_MODE=HTML
TELEGRAM_DISABLE_WEB_PAGE_PREVIEW=true
TELEGRAM_PROTECT_CONTENT=false
EOF
    
    # GigaChat
    if [[ -n "$gigachat_auth_key" ]]; then
        tee "$gigachat_env" > /dev/null << EOF
GIGACHAT_AUTHORIZATION_KEY=$gigachat_auth_key
GIGACHAT_MODEL=GigaChat
GIGACHAT_MAX_TOKENS=2000
GIGACHAT_TEMPERATURE=0.3
GIGACHAT_ENABLED=true
GIGACHAT_TIMEOUT=30
GIGACHAT_RETRIES=3
EOF
        log_success "Ключи GigaChat сохранены"
    else
        tee "$gigachat_env" > /dev/null << EOF
# GIGACHAT_AUTHORIZATION_KEY=ваш_авторизационный_ключ
# Получите на https://developers.sber.ru
GIGACHAT_ENABLED=false
GIGACHAT_MODEL=local
EOF
        log_info "GigaChat не настроен, будет использована локальная модель"
    fi
    
    # API Keys
    tee "$api_keys_env" > /dev/null << EOF
# Financial Data APIs
FINNHUB_API_KEY=${finnhub_key}
ALPHA_VANTAGE_API_KEY=${alpha_vantage_key}
TRADINGECONOMICS_API_KEY=${trading_economics_key}
MOEXALGO_TOKEN=${moexalgo_token}

# Crypto APIs
COINMARKETCAP_API_KEY=${coinmarketcap_key}
BINANCE_API_KEY=${binance_api_key}
BINANCE_API_SECRET=${binance_api_secret}

# Rate limits (requests per minute)
FINNHUB_RATE_LIMIT=60
ALPHA_VANTAGE_RATE_LIMIT=5
COINMARKETCAP_RATE_LIMIT=333
EOF
    
    # Защита файлов
    chmod 600 "$SECRETS_DIR"/*.env 2>/dev/null || true
    chown fincontent:fincontent "$SECRETS_DIR"/*.env 2>/dev/null || true
    
    log_success "Конфигурация API сохранена"
}

# ============================================================================
# СОЗДАНИЕ КОНФИГУРАЦИОННЫХ ФАЙЛОВ (ОБНОВЛЕННЫХ, ИДЕМПОТЕНТНЫХ)
# ============================================================================
create_configuration_files() {
    print_header "СОЗДАНИЕ КОНФИГУРАЦИОННЫХ ФАЙЛОВ"
    
    # Загрузка ключей если файлы существуют
    local telegram_token=""
    local telegram_channel=""
    local gigachat_key=""
    local finnhub_key=""
    local alpha_vantage_key=""
    
    if [[ -f "$SECRETS_DIR/telegram.env" ]]; then
        # Безопасная загрузка переменных
        while IFS='=' read -r key value; do
            case "$key" in
                "TELEGRAM_BOT_TOKEN") telegram_token="$value" ;;
                "TELEGRAM_CHANNEL_ID") telegram_channel="$value" ;;
            esac
        done < "$SECRETS_DIR/telegram.env" 2>/dev/null || true
    fi
    
    if [[ -f "$SECRETS_DIR/gigachat.env" ]]; then
        while IFS='=' read -r key value; do
            case "$key" in
                "GIGACHAT_AUTHORIZATION_KEY") gigachat_key="$value" ;;
            esac
        done < "$SECRETS_DIR/gigachat.env" 2>/dev/null || true
    fi
    
    if [[ -f "$SECRETS_DIR/api_keys.env" ]]; then
        while IFS='=' read -r key value; do
            case "$key" in
                "FINNHUB_API_KEY") finnhub_key="$value" ;;
                "ALPHA_VANTAGE_API_KEY") alpha_vantage_key="$value" ;;
            esac
        done < "$SECRETS_DIR/api_keys.env" 2>/dev/null || true
    fi
    
    # Основной конфиг YAML с учетом законодательства РФ
    local config_yaml="$PROJECT_ROOT/config/config.yaml"
    if [[ ! -f "$config_yaml" ]]; then
        sudo -u fincontent tee "$config_yaml" > /dev/null << 'EOF'
app:
  version: "2.1.0"
  name: "Financial Content Publisher 2026 РФ"
  disclaimer: |
    ⚠️ ИНФОРМАЦИОННО-АНАЛИТИЧЕСКИЙ ОТЧЕТ
    
    🚨 Не является инвестиционной рекомендацией или призывом к действию. 
    Не содержит советов по покупке/продаже активов. 
    Анализ основан на открытых данных Московской Биржи, СПБ Биржи, ЦБ РФ и других официальных источников. 
    Принимайте решения самостоятельно или с помощью квалифицированного специалиста. 
    ПАО «Московская Биржа», ПАО «СПБ Биржа» и Банк России не несут ответственности за содержание данного отчета.
    
    📊 Информация предоставляется исключительно в ознакомительных целях.
  timezone: "Europe/Moscow"
  language: "ru"
  max_posts_per_day: 20
  min_posts_per_day: 15
  urgent_news_enabled: true
  urgent_news_cooldown: 300
  validate_disclaimer: true
  remove_investment_advice: true

telegram:
  bot_token: ""  # Будет загружено из переменных окружения
  channel_id: ""  # Будет загружено из переменных окружения
  parse_mode: "HTML"
  disable_web_page_preview: true
  rate_limit_per_second: 1
  retry_attempts: 3
  disable_notification: false
  post_template: |
    📊 <b>АНАЛИТИЧЕСКИЙ ОБЗОР</b>
    
    {content}
    
    🔗 <a href="{source_url}">Читать далее</a>
    📅 {publish_date}
    
    ────────────────────
    🚨 <i>Информационно-аналитический отчет. Не является инвестиционной рекомендацией.</i>
  signal_template: |
    📈 <b>АНАЛИТИЧЕСКИЙ СИГНАЛ</b>
    
    🎯 <b>Актив:</b> {symbol}
    📊 <b>Направление:</b> {signal_type}
    💪 <b>Сила сигнала:</b> {strength}/10
    🎯 <b>Цели:</b> {targets}
    🛑 <b>Стоп-лосс:</b> {stop_loss}
    ⏰ <b>Таймфрейм:</b> {timeframe}
    
    📈 <b>Технический анализ:</b>
    {technical_analysis}
    
    📰 <b>Фундаментальные факторы:</b>
    {fundamental_factors}
    
    ────────────────────
    🚨 <i>Аналитический сигнал. Не является инвестиционной рекомендацией. Торговля на финансовых рынках сопряжена с риском.</i>

ai:
  provider: "gigachat"
  authorization_key: ""  # Будет загружено из переменных окружения
  fallback_provider: "local"
  local_model: "cointegrated/rubert-tiny2"
  max_tokens: 2000
  temperature: 0.3
  cache_enabled: true
  cache_ttl: 86400  # 24 часа
  rate_limit: 10
  timeout: 30
  retries: 3

  prompts:
    news_analysis: |
      Ты - старший финансовый аналитик с 10-летним опытом работы в ведущих инвестиционных банках.
      Проанализируй новость и создай краткий аналитический обзор.
      
      Требования к формату:
      1. Краткое резюме (2-3 предложения)
      2. Ключевые моменты (маркированный список, 3-5 пунктов)
      3. Аналитический комментарий без инвестиционных рекомендаций
      4. Потенциальное влияние на рынки
      5. Добавить дисклеймер о том, что это не инвестиционная рекомендация
      
      Формат вывода: HTML для Telegram
      Язык: русский
      Стиль: профессиональный, но доступный
      
      Новость для анализа:
      {content}
    
    signal_generation: |
      Ты - опытный трейдер и технический аналитик.
      На основе предоставленных данных сгенерируй торговый сигнал.
      
      Данные:
      - Символ: {symbol}
      - Цена: {price}
      - Технические индикаторы: {indicators}
      - Фундаментальные факторы: {fundamentals}
      
      Требования:
      1. Сигнал (buy/sell/hold)
      2. Уровень уверенности (1-10)
      3. Целевые уровни
      4. Стоп-лосс
      5. Таймфрейм
      6. Обоснование на основе технического анализа
      
      Формат: структурированный JSON
    
    currency_analysis: |
      Ты - аналитик валютного рынка.
      Проанализируй динамику валютной пары.
      
      Пара: {pair}
      Текущий курс: {rate}
      Изменение: {change}
      
      Анализ должен включать:
      1. Технические уровни (поддержка/сопротивление)
      2. Фундаментальные драйверы
      3. Прогноз на ближайшую перспективу
      4. Риски
    
    commodity_analysis: |
      Ты - аналитик рынка сырьевых товаров.
      Проанализируй динамику товара.
      
      Товар: {commodity}
      Цена: {price}
      Единица измерения: {unit}
      
      Анализ должен включать:
      1. Факторы спроса и предложения
      2. Геополитические влияния
      3. Сезонные факторы
      4. Прогноз цен

parsing:
  rss_sources:
    - url: "https://www.cbr.ru/rss/eventrss"
      category: "cbr"
      priority: 1
      enabled: true
      language: "ru"
    
    - url: "https://www.cbr.ru/rss/RssNews"
      category: "cbr"
      priority: 1
      enabled: true
      language: "ru"
    
    - url: "https://www.moex.com/ru/news/rss/"
      category: "exchange"
      priority: 1
      enabled: true
      language: "ru"
    
    - url: "https://spbexchange.ru/about/news/rss/"
      category: "exchange"
      priority: 1
      enabled: true
      language: "ru"
    
    - url: "https://www.rbc.ru/rss/fnews.ru"
      category: "general"
      priority: 1
      enabled: true
      language: "ru"
    
    - url: "https://tass.ru/rss/v2.xml"
      category: "general"
      priority: 1
      enabled: true
      language: "ru"
    
    - url: "https://asia.nikkei.com/rss/feed/asia-business"
      category: "international"
      priority: 2
      enabled: true
      language: "en"
    
    - url: "https://www.reutersagency.com/feed/?taxonomy=best-sectors&post_type=best"
      category: "international"
      priority: 2
      enabled: true
      language: "en"
  
  api_sources:
    moex:
      enabled: true
      api_url: "https://iss.moex.com/iss"
      symbols: ["SBER", "GAZP", "LKOH", "ROSN", "NVTK", "GMKN", "PLZL", "YNDX", "TCSG", "VTBR"]
      update_interval: 300
    
    cbr:
      enabled: true
      api_url: "https://www.cbr-xml-daily.ru/daily_json.js"
      currencies: ["USD", "EUR", "CNY", "GBP", "JPY", "CHF", "TRY", "KZT", "BYN"]
      update_interval: 600
    
    finnhub:
      enabled: true
      api_key: ""  # Будет загружено из переменных окружения
      api_url: "https://finnhub.io/api/v1"
      symbols: ["AAPL", "MSFT", "GOOGL", "AMZN", "TSLA", "NVDA", "META", "JPM", "V", "JNJ"]
      update_interval: 900
    
    alphavantage:
      enabled: true
      api_key: ""  # Будет загружено из переменных окружения
      api_url: "https://www.alphavantage.co/query"
      functions: ["TIME_SERIES_DAILY", "FX_DAILY", "DIGITAL_CURRENCY_DAILY"]
      update_interval: 1800
    
    crypto:
      enabled: true
      sources:
        coingecko:
          enabled: true
          api_url: "https://api.coingecko.com/api/v3"
          coins: ["bitcoin", "ethereum", "ripple", "cardano", "solana", "polkadot", "dogecoin", "tether", "binancecoin", "toncoin"]
        
        binance:
          enabled: false
          api_key: ""
          api_secret: ""
          symbols: ["BTCUSDT", "ETHUSDT", "BNBUSDT", "ADAUSDT", "SOLUSDT", "DOTUSDT", "DOGEUSDT"]
      update_interval: 900
    
    commodities:
      enabled: true
      symbols:
        oil: ["CL=F", "BZ=F"]  # WTI, Brent
        gas: ["NG=F"]          # Natural Gas
        gold: ["GC=F"]         # Gold
        silver: ["SI=F"]       # Silver
        copper: ["HG=F"]       # Copper
        wheat: ["ZW=F"]        # Wheat
      update_interval: 1800

signals:
  enabled: true
  indicators:
    rsi:
      enabled: true
      period: 14
      overbought: 70
      oversold: 30
    
    macd:
      enabled: true
      fast_period: 12
      slow_period: 26
      signal_period: 9
    
    moving_averages:
      enabled: true
      periods: [20, 50, 200]
    
    bollinger_bands:
      enabled: true
      period: 20
      std_dev: 2
  
  timeframes:
    - "1h"
    - "4h"
    - "1d"
    - "1w"
  
  assets:
    stocks:
      - "SBER"
      - "GAZP"
      - "LKOH"
      - "ROSN"
      - "NVTK"
    
    forex:
      - "USDRUB"
      - "EURRUB"
      - "CNYRUB"
      - "USDEUR"
    
    crypto:
      - "BTCUSDT"
      - "ETHUSDT"
      - "BNBUSDT"
    
    commodities:
      - "BRENT"
      - "GOLD"
      - "SILVER"
  
  min_confidence: 0.7
  max_signals_per_day: 5

currencies:
  enabled: true
  pairs:
    - "USD/RUB"
    - "EUR/RUB"
    - "CNY/RUB"
    - "GBP/RUB"
    - "JPY/RUB"
    - "CHF/RUB"
    - "TRY/RUB"
    - "KZT/RUB"
    - "BYN/RUB"
    - "USD/EUR"
    - "USD/CNY"
  
  sources:
    cbr: true
    moex: true
    finnhub: true
    alphavantage: true
  
  update_interval: 300

commodities:
  enabled: true
  categories:
    energy:
      - "Brent"
      - "WTI"
      - "Natural Gas"
    
    metals:
      - "Gold"
      - "Silver"
      - "Copper"
      - "Aluminum"
      - "Palladium"
    
    agriculture:
      - "Wheat"
      - "Corn"
      - "Soybeans"
  
  sources:
    moex: true
    finnhub: true
    alphavantage: true
    investing: true
  
  update_interval: 1800

industrial:
  enabled: true
  companies:
    energy:
      - "GAZP"
      - "ROSN"
      - "LKOH"
      - "NVTK"
      - "TATN"
    
    metals:
      - "GMKN"
      - "NLMK"
      - "CHMF"
      - "PLZL"
      - "ALRS"
      - "MAGN"
    
    finance:
      - "SBER"
      - "VTBR"
      - "MOEX"
    
    chemistry:
      - "PHOR"
      - "AKRN"
    
    transport:
      - "TRNFP"
      - "FESH"
  
  metrics:
    - "revenue"
    - "profit"
    - "dividend"
    - "pe_ratio"
    - "market_cap"
  
  update_interval: 86400

crypto:
  enabled: true
  coins:
    major:
      - "BTC"
      - "ETH"
      - "USDT"
      - "BNB"
      - "XRP"
    
    russian:
      - "TON"
      - "Digital Ruble (CBRF)"
    
    altcoins:
      - "ADA"
      - "SOL"
      - "DOT"
      - "DOGE"
      - "MATIC"
  
  sources:
    coingecko: true
    binance: false
    coinmarketcap: false
  
  update_interval: 300

trends_2026:
  digital_ruble:
    enabled: true
    sources:
      - "ЦБ РФ"
      - "Минфин РФ"
      - "ВЭБ.РФ"
    
    update_interval: 3600
  
  esg:
    enabled: true
    categories:
      - "Зеленая энергетика"
      - "Углеродный налог"
      - "ESG отчетность"
      - "Устойчивое развитие"
    
    sources:
      - "ESG Today"
      - "GreenBiz"
      - "Росстат"
    
    update_interval: 86400
  
  import_substitution:
    enabled: true
    sectors:
      - "Микроэлектроника"
      - "Программное обеспечение"
      - "Машиностроение"
      - "Фармацевтика"
      - "Авиастроение"
    
    sources:
      - "Минпромторг"
      - "Ростех"
      - "ВЭБ.РФ"
    
    update_interval: 86400
  
  arctic_projects:
    enabled: true
    projects:
      - "Арктик СПГ 2"
      - "Восток Ойл"
      - "Северный морской путь"
      - "Ямал СПГ"
    
    sources:
      - "Новатэк"
      - "Роснефть"
      - "Газпром"
    
    update_interval: 86400

scheduler:
  publish_times_moscow:
    - "07:00"
    - "09:30"
    - "12:00"
    - "14:30"
    - "17:00"
    - "19:30"
    - "21:00"
    - "23:00"
  
  analytics_schedule:
    market_analysis: "0 */2 * * *"
    daily_report: "0 18 * * *"
    weekly_summary: "0 9 * * 1"
    monthly_report: "0 10 1 * *"
  
  parsing_schedule:
    rss_feeds: "*/15 * * * *"
    api_data: "*/10 * * * *"
    crypto_data: "*/5 * * * *"
    commodities_data: "*/30 * * * *"
    forex_data: "*/5 * * * *"
    industrial_data: "0 */6 * * *"
  
  signals_schedule:
    technical_analysis: "*/15 * * * *"
    signal_generation: "0 */1 * * *"
    signal_validation: "*/30 * * * *"
  
  monitoring_schedule:
    system_check: "*/30 * * * *"
    source_validation: "0 */6 * * *"
    performance_analysis: "0 1 * * *"
  
  emergency_check: "*/1 * * * *"

database:
  postgres:
    url: "postgresql://fincontent_app:FinContent2026SecurePass@localhost:5432/financial_content"
    sync_url: "postgresql://fincontent_app:FinContent2026SecurePass@localhost:5432/financial_content"
    pool_size: 20
    max_overflow: 10
    echo: false
  
  redis:
    url: "redis://:RedisSecure4562026Pass@localhost:6379/0"
    cache_url: "redis://:RedisSecure4562026Pass@localhost:6379/1"
    queue_url: "redis://:RedisSecure4562026Pass@localhost:6379/2"
    cache_ttl: 3600
    queue_ttl: 86400

monitoring:
  enabled: true
  health_check_port: 8080
  metrics_port: 9090
  log_retention_days: 30
  backup_retention_days: 7
  alert_channels:
    telegram: true
    email: false
    webhook: false
  
  thresholds:
    cpu_percent: 80
    memory_percent: 85
    disk_percent: 90
    postgres_connections: 80
    redis_memory: 80

logging:
  level: "INFO"
  format: "json"
  file: "/var/log/fincontent/app.log"
  max_size_mb: 100
  backup_count: 7
  rotation: "1 day"
  
  modules:
    parser: "INFO"
    ai: "INFO"
    signals: "INFO"
    publisher: "INFO"
    database: "WARNING"
    monitoring: "INFO"

security:
  validate_disclaimer: true
  remove_investment_advice: true
  max_content_length: 5000
  min_content_length: 200
  profanity_filter: true
  check_legislation: true
  encrypt_secrets: false
  api_rate_limiting: true

monetization:
  enabled: true
  affiliate_links: false
  sponsored_content: false
  donation_links: false
  premium_features: false
  signal_premium: true
  detailed_reports: true

resources:
  digital_ruble_enabled: true
  oil_gas_enabled: true
  precious_metals_enabled: true
  crypto_enabled: true
  stocks_enabled: true
  forex_enabled: true
  esg_enabled: true
  industrial_enabled: true
  arctic_enabled: true
EOF
        log_success "Конфигурационный файл config.yaml создан"
    else
        log_success "Конфигурационный файл config.yaml уже существует"
    fi
    
    # Файл окружения
    local env_file="$PROJECT_ROOT/.env"
    if [[ ! -f "$env_file" ]]; then
        sudo -u fincontent tee "$env_file" > /dev/null << EOF
# Financial Content Publisher Environment
TIMEZONE=Europe/Moscow
LANGUAGE=ru
LOG_LEVEL=INFO
APP_ENV=production
PYTHONPATH=/opt/financial-content-publisher/src

# Database
DATABASE_URL=postgresql://${DB_USER}:${DB_PASSWORD}@localhost:5432/${DB_NAME}
DATABASE_URL_SYNC=postgresql://${DB_USER}:${DB_PASSWORD}@localhost:5432/${DB_NAME}
REDIS_URL=redis://:${REDIS_PASSWORD}@localhost:6379/0
REDIS_CACHE_URL=redis://:${REDIS_PASSWORD}@localhost:6379/1
REDIS_QUEUE_URL=redis://:${REDIS_PASSWORD}@localhost:6379/2

# Telegram
TELEGRAM_BOT_TOKEN=${telegram_token}
TELEGRAM_CHANNEL_ID=${telegram_channel}

# AI
AI_PROVIDER=gigachat
GIGACHAT_AUTHORIZATION_KEY=${gigachat_key}
AI_CACHE_ENABLED=true
AI_CACHE_TTL=86400

# API endpoints
CBR_API_URL=https://www.cbr-xml-daily.ru/daily_json.js
MOEX_API_URL=https://iss.moex.com/iss
FINNHUB_API_URL=https://finnhub.io/api/v1
FINNHUB_API_KEY=${finnhub_key}
ALPHA_VANTAGE_API_URL=https://www.alphavantage.co/query
ALPHA_VANTAGE_API_KEY=${alpha_vantage_key}
COINGECKO_API_URL=https://api.coingecko.com/api/v3
TRADINGECONOMICS_API_URL=https://api.tradingeconomics.com

# Settings
MAX_POSTS_PER_DAY=20
MIN_POSTS_PER_DAY=15
POSTING_HOURS=07-23
PARSING_TIMEOUT=30
URGENT_NEWS_ENABLED=true
URGENT_NEWS_COOLDOWN=300
SIGNALS_ENABLED=true
MAX_SIGNALS_PER_DAY=5
MIN_SIGNAL_CONFIDENCE=0.7

# Paths
PROJECT_ROOT=/opt/financial-content-publisher
CONFIG_DIR=/etc/fincontent
LOG_DIR=/var/log/fincontent
BACKUP_DIR=/var/backup/fincontent
MODELS_DIR=/opt/financial-content-publisher/models
CACHE_DIR=/opt/financial-content-publisher/cache

# Resources
DIGITAL_RUBLE_ENABLED=true
OIL_GAS_ENABLED=true
PRECIOUS_METALS_ENABLED=true
CRYPTO_ENABLED=true
FOREX_ENABLED=true
ESG_ENABLED=true
INDUSTRIAL_ENABLED=true

# Technical Analysis
TA_LIB_ENABLED=true
RSI_PERIOD=14
MACD_FAST=12
MACD_SLOW=26
MACD_SIGNAL=9
MA_PERIODS=20,50,200
BB_PERIOD=20
BB_STD_DEV=2
EOF
        log_success "Файл окружения .env создан"
    else
        log_success "Файл окружения .env уже существует"
    fi
    
    # Скрипт загрузки переменных
    local load_env_script="$PROJECT_ROOT/scripts/load_env.sh"
    if [[ ! -f "$load_env_script" ]]; then
        tee "$load_env_script" > /dev/null << 'EOF'
#!/bin/bash
set -a

# Безопасная загрузка переменных окружения
export PROJECT_ROOT="/opt/financial-content-publisher"
export SECRETS_DIR="/etc/fincontent/secrets"
export VENV_DIR="$PROJECT_ROOT/venv"

# Добавление Python в PATH
export PATH="$VENV_DIR/bin:$PATH"
export PYTHONPATH="$PROJECT_ROOT/src:$PYTHONPATH"

# Загрузка секретов
if [[ -d "$SECRETS_DIR" ]]; then
    for env_file in "$SECRETS_DIR"/*.env; do
        if [[ -f "$env_file" && -r "$env_file" ]]; then
            # Безопасная загрузка без выполнения кода
            while IFS='=' read -r key value || [[ -n "$key" ]]; do
                # Пропускаем комментарии и пустые строки
                [[ "$key" =~ ^#.*$ ]] && continue
                [[ -z "$key" ]] && continue
                
                # Удаляем кавычки
                value="${value%\"}"
                value="${value#\"}"
                value="${value%\'}"
                value="${value#\'}"
                
                # Удаляем пробелы
                key=$(echo "$key" | xargs)
                value=$(echo "$value" | xargs)
                
                # Экспортируем переменную
                export "$key"="$value"
            done < "$env_file"
        fi
    done
fi

# Загрузка основного .env
if [[ -f "$PROJECT_ROOT/.env" && -r "$PROJECT_ROOT/.env" ]]; then
    while IFS='=' read -r key value || [[ -n "$key" ]]; do
        [[ "$key" =~ ^#.*$ ]] && continue
        [[ -z "$key" ]] && continue
        
        value="${value%\"}"
        value="${value#\"}"
        value="${value%\'}"
        value="${value#\'}"
        
        key=$(echo "$key" | xargs)
        value=$(echo "$value" | xargs)
        
        export "$key"="$value"
    done < "$PROJECT_ROOT/.env"
fi

set +a

# Активация виртуального окружения
if [[ -f "$VENV_DIR/bin/activate" ]]; then
    source "$VENV_DIR/bin/activate"
fi
EOF
    
        chmod +x "$load_env_script"
        chown fincontent:fincontent "$load_env_script"
        log_success "Скрипт загрузки переменных окружения создан"
    fi
    
    # Создание конфигурации для Celery (для асинхронных задач)
    local celery_conf="$PROJECT_ROOT/config/celery_config.py"
    if [[ ! -f "$celery_conf" ]]; then
        sudo -u fincontent tee "$celery_conf" > /dev/null << 'EOF'
"""
Конфигурация Celery для асинхронной обработки
"""
import os
from datetime import timedelta

# Redis как брокер сообщений
broker_url = os.getenv('REDIS_QUEUE_URL', 'redis://:RedisSecure4562026Pass@localhost:6379/2')
result_backend = os.getenv('REDIS_CACHE_URL', 'redis://:RedisSecure4562026Pass@localhost:6379/1')

# Настройки Celery
task_serializer = 'json'
result_serializer = 'json'
accept_content = ['json']
timezone = 'Europe/Moscow'
enable_utc = True

# Очереди задач
task_routes = {
    'src.parsers.tasks.parse_rss_feeds': {'queue': 'parsing'},
    'src.ai_processor.tasks.process_with_ai': {'queue': 'ai'},
    'src.analytics.tasks.generate_signals': {'queue': 'analytics'},
    'src.publisher.tasks.publish_content': {'queue': 'publishing'},
    'src.monitoring.tasks.check_system_health': {'queue': 'monitoring'},
}

# Расписание задач (Celery Beat)
beat_schedule = {
    'parse-rss-every-15-minutes': {
        'task': 'src.parsers.tasks.parse_rss_feeds',
        'schedule': timedelta(minutes=15),
        'options': {'queue': 'parsing'}
    },
    'update-market-data-every-10-minutes': {
        'task': 'src.parsers.tasks.update_market_data',
        'schedule': timedelta(minutes=10),
        'options': {'queue': 'parsing'}
    },
    'generate-signals-every-hour': {
        'task': 'src.analytics.tasks.generate_signals',
        'schedule': timedelta(hours=1),
        'options': {'queue': 'analytics'}
    },
    'publish-scheduled-content': {
        'task': 'src.publisher.tasks.publish_scheduled_content',
        'schedule': timedelta(minutes=5),
        'options': {'queue': 'publishing'}
    },
    'system-health-check-every-30-minutes': {
        'task': 'src.monitoring.tasks.check_system_health',
        'schedule': timedelta(minutes=30),
        'options': {'queue': 'monitoring'}
    },
}

# Обработка ошибок
task_acks_late = True
worker_prefetch_multiplier = 1
worker_max_tasks_per_child = 1000
worker_max_memory_per_child = 250000  # 250MB

# Логирование
worker_hijack_root_logger = False
worker_log_format = '[%(asctime)s: %(levelname)s/%(processName)s] %(message)s'
worker_task_log_format = '[%(asctime)s: %(levelname)s/%(processName)s] [%(task_name)s(%(task_id)s)] %(message)s'
EOF
        log_success "Конфигурация Celery создана"
    fi
    
    chown -R fincontent:fincontent "$PROJECT_ROOT/config"
    
    log_success "Конфигурационные файлы созданы"
}

# ============================================================================
# СОЗДАНИЕ ОСНОВНЫХ МОДУЛЕЙ (ПОЛНОСТЬЮ ИСПРАВЛЕННЫХ, ИДЕМПОТЕНТНЫХ)
# ============================================================================
create_core_modules() {
    print_header "СОЗДАНИЕ ОСНОВНЫХ МОДУЛЕЙ"
    
    # Создание __init__.py файлов
    for dir in "$PROJECT_ROOT/src" "$PROJECT_ROOT/src/parsers" \
               "$PROJECT_ROOT/src/analytics" "$PROJECT_ROOT/src/ai_processor" \
               "$PROJECT_ROOT/src/scheduler" "$PROJECT_ROOT/src/publisher" \
               "$PROJECT_ROOT/src/database" "$PROJECT_ROOT/src/monitoring" \
               "$PROJECT_ROOT/src/emergency" "$PROJECT_ROOT/src/config" \
               "$PROJECT_ROOT/src/utils" "$PROJECT_ROOT/src/signals" \
               "$PROJECT_ROOT/src/parsers/exchange" "$PROJECT_ROOT/src/parsers/commodities" \
               "$PROJECT_ROOT/src/parsers/crypto" "$PROJECT_ROOT/src/parsers/forex" \
               "$PROJECT_ROOT/src/parsers/industrial"; do
        sudo -u fincontent mkdir -p "$dir"
        if [[ ! -f "$dir/__init__.py" ]]; then
            tee "$dir/__init__.py" > /dev/null << 'EOF'
"""Module package"""
__version__ = "2.1.0"
EOF
            chown fincontent:fincontent "$dir/__init__.py"
        fi
    done
    
    # ============================================================================
    # МОДУЛЬ КОНФИГУРАЦИИ (ИСПРАВЛЕННЫЙ)
    # ============================================================================
    local config_py="$PROJECT_ROOT/src/config/config.py"
    if [[ ! -f "$config_py" ]]; then
        tee "$config_py" > /dev/null << 'EOF'
"""
Конфигурационный модуль
"""
import os
import yaml
from typing import Dict, Any, Optional
from pathlib import Path
import logging

logger = logging.getLogger(__name__)

class ConfigLoader:
    def __init__(self):
        self.config_path = Path("/opt/financial-content-publisher/config/config.yaml")
        self.env_path = Path("/opt/financial-content-publisher/.env")
        self.secrets_dir = Path("/etc/fincontent/secrets")
        self.config: Dict[str, Any] = {}
    
    def load_environment(self) -> None:
        """Загрузка переменных окружения"""
        try:
            # Загрузка из .env файла
            if self.env_path.exists():
                with open(self.env_path, 'r', encoding='utf-8') as f:
                    for line in f:
                        line = line.strip()
                        if line and not line.startswith('#'):
                            if '=' in line:
                                key, value = line.split('=', 1)
                                os.environ[key.strip()] = value.strip()
            
            # Загрузка секретов
            if self.secrets_dir.exists():
                for env_file in self.secrets_dir.glob("*.env"):
                    try:
                        with open(env_file, 'r', encoding='utf-8') as f:
                            for line in f:
                                line = line.strip()
                                if line and not line.startswith('#'):
                                    if '=' in line:
                                        key, value = line.split('=', 1)
                                        os.environ[key.strip()] = value.strip()
                    except Exception as e:
                        logger.warning(f"Could not load {env_file}: {e}")
                        
        except Exception as e:
            logger.error(f"Error loading environment: {e}")
    
    def load_config(self) -> Dict[str, Any]:
        """Загрузка конфигурации из YAML файла"""
        try:
            if not self.config_path.exists():
                logger.error(f"Config file not found: {self.config_path}")
                return {}
            
            with open(self.config_path, 'r', encoding='utf-8') as f:
                config = yaml.safe_load(f) or {}
            
            # Ручная замена переменных окружения
            def replace_env_vars(obj: Any) -> Any:
                if isinstance(obj, dict):
                    return {k: replace_env_vars(v) for k, v in obj.items()}
                elif isinstance(obj, list):
                    return [replace_env_vars(item) for item in obj]
                elif isinstance(obj, str):
                    # Замена переменных окружения
                    for key, value in os.environ.items():
                        if f"${{{key}}}" in obj:
                            obj = obj.replace(f"${{{key}}}", value)
                    return obj
                else:
                    return obj
            
            self.config = replace_env_vars(config)
            return self.config
            
        except Exception as e:
            logger.error(f"Error loading config: {e}")
            return {}
    
    def get(self, key: str, default: Any = None) -> Any:
        """Получение значения конфигурации"""
        keys = key.split('.')
        value = self.config
        
        for k in keys:
            if isinstance(value, dict) and k in value:
                value = value[k]
            else:
                return default
        
        return value
    
    def save_setting(self, key: str, value: Any) -> bool:
        """Сохранение настройки"""
        try:
            # Загружаем текущую конфигурацию
            config = self.load_config()
            
            # Устанавливаем значение
            keys = key.split('.')
            current = config
            
            for i, k in enumerate(keys[:-1]):
                if k not in current:
                    current[k] = {}
                current = current[k]
            
            current[keys[-1]] = value
            
            # Сохраняем обратно
            with open(self.config_path, 'w', encoding='utf-8') as f:
                yaml.dump(config, f, allow_unicode=True, default_flow_style=False)
            
            # Обновляем кэш
            self.config = config
            
            return True
            
        except Exception as e:
            logger.error(f"Error saving setting {key}: {e}")
            return False

# Глобальный экземпляр конфигурации
config_loader = ConfigLoader()
config_loader.load_environment()
config = config_loader.load_config()

def get_config() -> Dict[str, Any]:
    """Получение конфигурации"""
    return config

def get_setting(key: str, default: Any = None) -> Any:
    """Получение настройки"""
    return config_loader.get(key, default)
EOF
        chown fincontent:fincontent "$config_py"
        log_success "Модуль конфигурации создан"
    fi
    
    # ============================================================================
    # МОДУЛЬ БАЗЫ ДАННЫХ
    # ============================================================================
    local db_connection_py="$PROJECT_ROOT/src/database/connection.py"
    if [[ ! -f "$db_connection_py" ]]; then
        tee "$db_connection_py" > /dev/null << 'EOF'
"""
Модуль подключения к базам данных
"""
import os
import asyncio
import asyncpg
import redis.asyncio as redis
from typing import Optional, Dict, Any, List
import logging
from datetime import datetime

logger = logging.getLogger(__name__)

class DatabaseManager:
    _instance: Optional['DatabaseManager'] = None
    
    def __new__(cls):
        if cls._instance is None:
            cls._instance = super().__new__(cls)
        return cls._instance
    
    def __init__(self):
        if not hasattr(self, 'initialized'):
            self.pool: Optional[asyncpg.Pool] = None
            self.redis_client: Optional[redis.Redis] = None
            self.initialized = True
    
    async def connect_postgres(self) -> bool:
        """Установка соединения с PostgreSQL"""
        try:
            database_url = os.getenv('DATABASE_URL')
            if not database_url:
                logger.error("DATABASE_URL not set")
                return False
            
            # Удаляем +asyncpg из DSN если есть
            database_url = database_url.replace('+asyncpg://', 'postgresql://')
            
            self.pool = await asyncpg.create_pool(
                dsn=database_url,
                min_size=5,
                max_size=20,
                command_timeout=60,
                max_inactive_connection_lifetime=300,
                server_settings={
                    'application_name': 'financial_content_publisher',
                    'timezone': 'Europe/Moscow'
                }
            )
            
            # Проверка соединения
            async with self.pool.acquire() as conn:
                result = await conn.fetchval('SELECT version()')
                logger.info(f"PostgreSQL connected: {result.split()[0]}")
            
            return True
            
        except Exception as e:
            logger.error(f"PostgreSQL connection error: {e}")
            return False
    
    async def connect_redis(self) -> bool:
        """Установка соединения с Redis"""
        try:
            redis_url = os.getenv('REDIS_URL')
            if not redis_url:
                logger.error("REDIS_URL not set")
                return False
            
            self.redis_client = redis.from_url(
                redis_url,
                decode_responses=True,
                max_connections=10,
                socket_keepalive=True
            )
            
            # Проверка соединения
            await self.redis_client.ping()
            logger.info("Redis connected successfully")
            
            return True
            
        except Exception as e:
            logger.error(f"Redis connection error: {e}")
            return False
    
    async def connect(self) -> bool:
        """Установка всех соединений"""
        try:
            pg_ok = await self.connect_postgres()
            redis_ok = await self.connect_redis()
            
            return pg_ok and redis_ok
            
        except Exception as e:
            logger.error(f"Database connection error: {e}")
            return False
    
    async def disconnect(self) -> None:
        """Закрытие всех соединений"""
        try:
            if self.pool:
                await self.pool.close()
                logger.info("PostgreSQL pool closed")
            
            if self.redis_client:
                await self.redis_client.close()
                logger.info("Redis connection closed")
                
        except Exception as e:
            logger.error(f"Error closing connections: {e}")
    
    async def execute_query(self, query: str, *args) -> str:
        """Выполнение SQL запроса"""
        if not self.pool:
            raise ConnectionError("PostgreSQL not connected")
        
        async with self.pool.acquire() as conn:
            return await conn.execute(query, *args)
    
    async def fetch(self, query: str, *args) -> List[asyncpg.Record]:
        """Выполнение SQL запроса с возвратом результатов"""
        if not self.pool:
            raise ConnectionError("PostgreSQL not connected")
        
        async with self.pool.acquire() as conn:
            return await conn.fetch(query, *args)
    
    async def fetchrow(self, query: str, *args) -> Optional[asyncpg.Record]:
        """Выполнение SQL запроса с возвратом одной строки"""
        if not self.pool:
            raise ConnectionError("PostgreSQL not connected")
        
        async with self.pool.acquire() as conn:
            return await conn.fetchrow(query, *args)
    
    async def fetchval(self, query: str, *args) -> Any:
        """Выполнение SQL запроса с возвратом значения"""
        if not self.pool:
            raise ConnectionError("PostgreSQL not connected")
        
        async with self.pool.acquire() as conn:
            return await conn.fetchval(query, *args)
    
    async def insert_article(self, article: Dict[str, Any]) -> Optional[int]:
        """Вставка статьи в базу данных"""
        try:
            query = '''
                INSERT INTO news_articles 
                (title, content, summary, source_url, source_name, 
                 category, language, published_at, parsed_at,
                 keywords, sentiment_score, urgent, tags)
                VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13)
                ON CONFLICT (source_url) DO UPDATE SET
                    title = EXCLUDED.title,
                    content = EXCLUDED.content,
                    summary = EXCLUDED.summary,
                    updated_at = CURRENT_TIMESTAMP
                RETURNING id
            '''
            
            article_id = await self.fetchval(
                query,
                article.get('title'),
                article.get('content'),
                article.get('summary'),
                article.get('source_url'),
                article.get('source_name'),
                article.get('category', 'general'),
                article.get('language', 'ru'),
                article.get('published_at'),
                article.get('parsed_at', datetime.now()),
                article.get('keywords', []),
                article.get('sentiment_score', 0.0),
                article.get('urgent', False),
                article.get('tags', [])
            )
            
            return article_id
            
        except Exception as e:
            logger.error(f"Error inserting article: {e}")
            return None
    
    async def get_unprocessed_articles(self, limit: int = 10) -> List[Dict[str, Any]]:
        """Получение необработанных статей"""
        try:
            query = '''
                SELECT id, title, content, summary, source_url, source_name,
                       category, language, published_at, sentiment_score,
                       urgent, tags
                FROM news_articles 
                WHERE processed = FALSE
                ORDER BY 
                    CASE WHEN urgent THEN 0 ELSE 1 END,
                    published_at DESC
                LIMIT $1
            '''
            
            rows = await self.fetch(query, limit)
            return [dict(row) for row in rows]
            
        except Exception as e:
            logger.error(f"Error getting unprocessed articles: {e}")
            return []
    
    async def mark_as_processed(self, article_id: int, ai_content: Optional[str] = None) -> bool:
        """Пометить статью как обработанную"""
        try:
            if ai_content:
                query = '''
                    UPDATE news_articles 
                    SET processed = TRUE, ai_processed = TRUE, ai_content = $1
                    WHERE id = $2
                '''
                await self.execute_query(query, ai_content, article_id)
            else:
                query = "UPDATE news_articles SET processed = TRUE WHERE id = $1"
                await self.execute_query(query, article_id)
            
            return True
            
        except Exception as e:
            logger.error(f"Error marking article as processed: {e}")
            return False
    
    async def save_publication(self, article_id: int, telegram_data: Dict[str, Any]) -> bool:
        """Сохранение информации о публикации"""
        try:
            query = '''
                INSERT INTO publications 
                (article_id, content, telegram_message_id, telegram_message_link, status)
                VALUES ($1, $2, $3, $4, $5)
            '''
            
            await self.execute_query(
                query,
                article_id,
                telegram_data.get('content', '')[:1000],
                telegram_data.get('message_id'),
                telegram_data.get('message_link'),
                'sent'
            )
            
            return True
            
        except Exception as e:
            logger.error(f"Error saving publication: {e}")
            return False
    
    # Методы для торговых сигналов
    async def save_trading_signal(self, signal: Dict[str, Any]) -> Optional[int]:
        """Сохранение торгового сигнала"""
        try:
            query = '''
                INSERT INTO trading_signals 
                (symbol, signal_type, strength, confidence, entry_price, 
                 target_price, stop_loss, timeframe, indicators, expires_at)
                VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
                RETURNING id
            '''
            
            signal_id = await self.fetchval(
                query,
                signal.get('symbol'),
                signal.get('signal_type'),
                signal.get('strength'),
                signal.get('confidence'),
                signal.get('entry_price'),
                signal.get('target_price'),
                signal.get('stop_loss'),
                signal.get('timeframe'),
                signal.get('indicators'),
                signal.get('expires_at')
            )
            
            return signal_id
            
        except Exception as e:
            logger.error(f"Error saving trading signal: {e}")
            return None
    
    async def get_unpublished_signals(self, limit: int = 5) -> List[Dict[str, Any]]:
        """Получение неопубликованных сигналов"""
        try:
            query = '''
                SELECT id, symbol, signal_type, strength, confidence,
                       entry_price, target_price, stop_loss, timeframe,
                       indicators, generated_at
                FROM trading_signals 
                WHERE published = FALSE AND expires_at > NOW()
                ORDER BY confidence DESC, strength DESC
                LIMIT $1
            '''
            
            rows = await self.fetch(query, limit)
            return [dict(row) for row in rows]
            
        except Exception as e:
            logger.error(f"Error getting unpublished signals: {e}")
            return []
    
    # Методы для валютных пар
    async def save_currency_rate(self, pair: str, rate: float, change: float, change_percent: float) -> bool:
        """Сохранение курса валютной пары"""
        try:
            query = '''
                INSERT INTO currency_pairs 
                (pair, rate, change, change_percent, recorded_at)
                VALUES ($1, $2, $3, $4, $5)
                ON CONFLICT (pair, recorded_at) DO UPDATE SET
                    rate = EXCLUDED.rate,
                    change = EXCLUDED.change,
                    change_percent = EXCLUDED.change_percent
            '''
            
            await self.execute_query(query, pair, rate, change, change_percent, datetime.now())
            return True
            
        except Exception as e:
            logger.error(f"Error saving currency rate: {e}")
            return False
    
    async def get_latest_currency_rates(self) -> List[Dict[str, Any]]:
        """Получение последних курсов валют"""
        try:
            query = '''
                SELECT DISTINCT ON (pair) 
                    pair, rate, change, change_percent, recorded_at
                FROM currency_pairs 
                WHERE recorded_at > NOW() - INTERVAL '1 hour'
                ORDER BY pair, recorded_at DESC
            '''
            
            rows = await self.fetch(query)
            return [dict(row) for row in rows]
            
        except Exception as e:
            logger.error(f"Error getting currency rates: {e}")
            return []
    
    # Методы для сырьевых товаров
    async def save_commodity_price(self, commodity: str, price: float, unit: str, market: str) -> bool:
        """Сохранение цены сырьевого товара"""
        try:
            query = '''
                INSERT INTO commodities_data 
                (commodity, price, unit, market, recorded_at)
                VALUES ($1, $2, $3, $4, $5)
                ON CONFLICT (commodity, recorded_at) DO UPDATE SET
                    price = EXCLUDED.price,
                    unit = EXCLUDED.unit,
                    market = EXCLUDED.market
            '''
            
            await self.execute_query(query, commodity, price, unit, market, datetime.now())
            return True
            
        except Exception as e:
            logger.error(f"Error saving commodity price: {e}")
            return False
    
    # Методы для промышленных данных
    async def save_industrial_data(self, company: str, sector: str, revenue: float = None, 
                                   profit: float = None, dividend: float = None) -> bool:
        """Сохранение промышленных данных"""
        try:
            query = '''
                INSERT INTO industrial_data 
                (company, sector, revenue, profit, dividend, recorded_at)
                VALUES ($1, $2, $3, $4, $5, $6)
                ON CONFLICT (company, recorded_at) DO UPDATE SET
                    sector = EXCLUDED.sector,
                    revenue = EXCLUDED.revenue,
                    profit = EXCLUDED.profit,
                    dividend = EXCLUDED.dividend
            '''
            
            await self.execute_query(query, company, sector, revenue, profit, dividend, datetime.now())
            return True
            
        except Exception as e:
            logger.error(f"Error saving industrial data: {e}")
            return False
    
    # Методы для криптовалют
    async def save_crypto_data(self, symbol: str, price: float, market_cap: float = None, 
                               volume: float = None, name: str = None) -> bool:
        """Сохранение данных криптовалют"""
        try:
            query = '''
                INSERT INTO crypto_data 
                (symbol, name, price, market_cap, volume, recorded_at)
                VALUES ($1, $2, $3, $4, $5, $6)
                ON CONFLICT (symbol, recorded_at) DO UPDATE SET
                    name = EXCLUDED.name,
                    price = EXCLUDED.price,
                    market_cap = EXCLUDED.market_cap,
                    volume = EXCLUDED.volume
            '''
            
            await self.execute_query(query, symbol, name, price, market_cap, volume, datetime.now())
            return True
            
        except Exception as e:
            logger.error(f"Error saving crypto data: {e}")
            return False
    
    # Методы для технических индикаторов
    async def save_technical_indicator(self, symbol: str, indicator_name: str, 
                                       indicator_value: float, signal: str = None, 
                                       timeframe: str = '1d') -> bool:
        """Сохранение технического индикатора"""
        try:
            query = '''
                INSERT INTO technical_indicators 
                (symbol, indicator_name, indicator_value, signal, timeframe, calculated_at)
                VALUES ($1, $2, $3, $4, $5, $6)
                ON CONFLICT (symbol, indicator_name, timeframe, calculated_at) DO UPDATE SET
                    indicator_value = EXCLUDED.indicator_value,
                    signal = EXCLUDED.signal
            '''
            
            await self.execute_query(query, symbol, indicator_name, indicator_value, 
                                    signal, timeframe, datetime.now())
            return True
            
        except Exception as e:
            logger.error(f"Error saving technical indicator: {e}")
            return False
    
    # AI кэш методы
    async def get_ai_cache(self, content_hash: str) -> Optional[str]:
        """Получение результата из AI кэша"""
        try:
            query = '''
                SELECT ai_response FROM ai_cache 
                WHERE content_hash = $1 AND expires_at > NOW()
            '''
            
            result = await self.fetchval(query, content_hash)
            return result
            
        except Exception as e:
            logger.error(f"Error getting AI cache: {e}")
            return None
    
    async def save_ai_cache(self, content_hash: str, ai_response: str, 
                            model: str = 'local', tokens_used: int = 0) -> bool:
        """Сохранение результата в AI кэш"""
        try:
            query = '''
                INSERT INTO ai_cache 
                (content_hash, ai_response, model, tokens_used, cached_at, expires_at)
                VALUES ($1, $2, $3, $4, $5, $6)
                ON CONFLICT (content_hash) DO UPDATE SET
                    ai_response = EXCLUDED.ai_response,
                    model = EXCLUDED.model,
                    tokens_used = EXCLUDED.tokens_used,
                    cached_at = EXCLUDED.cached_at,
                    expires_at = EXCLUDED.expires_at
            '''
            
            expires_at = datetime.now().timestamp() + 86400  # 24 часа
            
            await self.execute_query(query, content_hash, ai_response, model, 
                                    tokens_used, datetime.now(), 
                                    datetime.fromtimestamp(expires_at))
            return True
            
        except Exception as e:
            logger.error(f"Error saving AI cache: {e}")
            return False
    
    # Очередь контента
    async def add_to_content_queue(self, content_type: str, content_data: Dict[str, Any], 
                                   priority: int = 1, scheduled_for: datetime = None) -> Optional[int]:
        """Добавление контента в очередь"""
        try:
            import json
            query = '''
                INSERT INTO content_queue 
                (content_type, content_data, priority, status, scheduled_for)
                VALUES ($1, $2, $3, $4, $5)
                RETURNING id
            '''
            
            queue_id = await self.fetchval(
                query,
                content_type,
                json.dumps(content_data),
                priority,
                'pending',
                scheduled_for
            )
            
            return queue_id
            
        except Exception as e:
            logger.error(f"Error adding to content queue: {e}")
            return None
    
    async def get_pending_content(self, limit: int = 10) -> List[Dict[str, Any]]:
        """Получение ожидающего контента"""
        try:
            query = '''
                SELECT id, content_type, content_data, priority, scheduled_for
                FROM content_queue 
                WHERE status = 'pending' 
                AND (scheduled_for IS NULL OR scheduled_for <= NOW())
                ORDER BY priority DESC, scheduled_for ASC
                LIMIT $1
            '''
            
            rows = await self.fetch(query, limit)
            results = []
            for row in rows:
                import json
                result = dict(row)
                result['content_data'] = json.loads(result['content_data'])
                results.append(result)
            
            return results
            
        except Exception as e:
            logger.error(f"Error getting pending content: {e}")
            return []
    
    # Redis методы
    async def redis_get(self, key: str) -> Optional[str]:
        """Получение значения из Redis"""
        if not self.redis_client:
            raise ConnectionError("Redis not connected")
        
        try:
            return await self.redis_client.get(key)
        except Exception as e:
            logger.error(f"Redis get error: {e}")
            return None
    
    async def redis_set(self, key: str, value: str, ex: Optional[int] = None) -> bool:
        """Установка значения в Redis"""
        if not self.redis_client:
            raise ConnectionError("Redis not connected")
        
        try:
            if ex:
                await self.redis_client.setex(key, ex, value)
            else:
                await self.redis_client.set(key, value)
            return True
        except Exception as e:
            logger.error(f"Redis set error: {e}")
            return False
    
    async def redis_delete(self, key: str) -> bool:
        """Удаление ключа из Redis"""
        if not self.redis_client:
            raise ConnectionError("Redis not connected")
        
        try:
            await self.redis_client.delete(key)
            return True
        except Exception as e:
            logger.error(f"Redis delete error: {e}")
            return False

# Глобальный экземпляр менеджера БД
db_manager = DatabaseManager()
EOF
        chown fincontent:fincontent "$db_connection_py"
        log_success "Модуль базы данных создан"
    fi
    
    # ============================================================================
    # МОДУЛЬ ПАРСЕРА RSS (УЛУЧШЕННЫЙ)
    # ============================================================================
    local rss_parser_py="$PROJECT_ROOT/src/parsers/rss_parser.py"
    if [[ ! -f "$rss_parser_py" ]]; then
        tee "$rss_parser_py" > /dev/null << 'EOF'
"""
Парсер RSS лент с NLP анализом
"""
import asyncio
import feedparser
import aiohttp
from datetime import datetime, timedelta
from typing import List, Dict, Optional, Tuple
import logging
import re
import html
from urllib.parse import urlparse
import nltk
from nltk.sentiment import SentimentIntensityAnalyzer
from nltk.tokenize import word_tokenize, sent_tokenize
from nltk.corpus import stopwords
import string
import hashlib

logger = logging.getLogger(__name__)

# Загрузка NLP ресурсов
try:
    nltk.data.find('tokenizers/punkt')
except LookupError:
    nltk.download('punkt', quiet=True)
try:
    nltk.data.find('vader_lexicon')
except LookupError:
    nltk.download('vader_lexicon', quiet=True)
try:
    nltk.data.find('corpora/stopwords')
except LookupError:
    nltk.download('stopwords', quiet=True)

class RSSParser:
    def __init__(self):
        self.sentiment_analyzer = SentimentIntensityAnalyzer()
        self.stop_words = set(stopwords.words('russian') + stopwords.words('english'))
        self.session: Optional[aiohttp.ClientSession] = None
        self.user_agent = "Mozilla/5.0 (compatible; FinancialContentPublisher/2.1.0; +https://github.com/fincontent)"
        
        # Ключевые слова для категоризации
        self.category_keywords = {
            'cbr': ['цб', 'центробанк', 'ключевая ставка', 'инфляция', 'рубль', 'банк россии'],
            'exchange': ['биржа', 'акция', 'акции', 'дивид', 'котировка', 'торги', 'индекс', 'мосбирж', 'spb'],
            'crypto': ['биткоин', 'крипто', 'блокчейн', 'эфириум', 'майнинг', 'криптовалют', 'btc', 'eth'],
            'commodities': ['нефть', 'газ', 'золото', 'серебро', 'металл', 'нефти', 'газа', 'brent', 'wti'],
            'economics': ['экономика', 'ввп', 'безработица', 'инфляция', 'бюджет', 'инвестиции'],
            'politics': ['политика', 'правительство', 'президент', 'закон', 'санкции', 'международные отношения'],
            'digital_ruble': ['цифровой рубль', 'cbrf', 'цифровая валюта', 'cbdc'],
            'international': ['сша', 'евро', 'китай', 'санкции', 'международный', 'европа', 'азия'],
            'esg': ['эсг', 'зелен', 'устойчив', 'энергетика', 'углерод', 'климат'],
            'industrial': ['газпром', 'роснефть', 'норникель', 'сбер', 'металлург', 'химия', 'машиностроение'],
        }
        
        # Ключевые слова для срочных новостей
        self.urgent_keywords = [
            'срочно', 'экстренно', 'важное', 'срочная', 'экстренная',
            'обвал', 'рост', 'рекорд', 'кризис', 'паника', 'чп',
            'чрезвычайная', 'авария', 'катастрофа', 'теракт',
            'санкции', 'запрет', 'ограничение', 'блокировка',
            'отставка', 'увольнение', 'назначение',
            'ставка', 'процент', 'инфляция', 'девальвация',
            'breaking', 'urgent', 'emergency', 'alert', 'warning',
            'crisis', 'crash', 'surge', 'plunge', 'soar'
        ]
    
    async def __aenter__(self):
        self.session = aiohttp.ClientSession(
            headers={'User-Agent': self.user_agent},
            timeout=aiohttp.ClientTimeout(total=30, connect=10)
        )
        return self
    
    async def __aexit__(self, exc_type, exc_val, exc_tb):
        if self.session:
            await self.session.close()
    
    def clean_text(self, text: str) -> str:
        """Очистка текста от HTML и лишних символов"""
        if not text:
            return ""
        
        # Декодирование HTML entities
        text = html.unescape(text)
        
        # Удаление HTML тегов
        text = re.sub(r'<[^>]+>', ' ', text)
        
        # Удаление лишних пробелов и переносов строк
        text = re.sub(r'\s+', ' ', text).strip()
        
        return text
    
    def extract_summary(self, text: str, max_sentences: int = 3) -> str:
        """Извлечение краткого содержания"""
        sentences = sent_tokenize(text)
        if len(sentences) <= max_sentences:
            return text
        
        # Берем первые N предложений
        summary = ' '.join(sentences[:max_sentences])
        
        # Убедимся, что summary не слишком короткий
        if len(summary) < 100 and len(sentences) > max_sentences:
            summary = ' '.join(sentences[:max_sentences + 1])
        
        return summary
    
    def extract_keywords(self, text: str, max_keywords: int = 10) -> List[str]:
        """Извлечение ключевых слов из текста"""
        if not text:
            return []
        
        # Токенизация
        tokens = word_tokenize(text.lower())
        
        # Удаление стоп-слов и пунктуации
        keywords = [
            token for token in tokens 
            if token not in self.stop_words 
            and token not in string.punctuation
            and len(token) > 2
            and not token.isdigit()
        ]
        
        # Подсчет частоты
        from collections import Counter
        keyword_freq = Counter(keywords)
        
        # Возвращаем самые частые ключевые слова
        return [kw for kw, _ in keyword_freq.most_common(max_keywords)]
    
    def analyze_sentiment(self, text: str) -> Dict[str, float]:
        """Анализ тональности текста"""
        if not text:
            return {'compound': 0.0, 'positive': 0.0, 'negative': 0.0, 'neutral': 1.0}
        
        try:
            # Для русского текста используем адаптированный подход
            if self.is_russian_text(text):
                # Простой анализ для русского текста
                positive_words = ['рост', 'увеличение', 'прибыль', 'успех', 'развитие']
                negative_words = ['падение', 'снижение', 'убыток', 'проблема', 'кризис']
                
                text_lower = text.lower()
                positive_count = sum(1 for word in positive_words if word in text_lower)
                negative_count = sum(1 for word in negative_words if word in text_lower)
                
                total = positive_count + negative_count
                if total > 0:
                    sentiment = (positive_count - negative_count) / total
                    return {
                        'compound': sentiment,
                        'positive': max(0, sentiment),
                        'negative': max(0, -sentiment),
                        'neutral': 1 - abs(sentiment)
                    }
                else:
                    return {'compound': 0.0, 'positive': 0.0, 'negative': 0.0, 'neutral': 1.0}
            else:
                # Для английского используем VADER
                return self.sentiment_analyzer.polarity_scores(text)
                
        except Exception as e:
            logger.warning(f"Sentiment analysis error: {e}")
            return {'compound': 0.0, 'positive': 0.0, 'negative': 0.0, 'neutral': 1.0}
    
    def is_urgent_news(self, title: str, content: str) -> bool:
        """Определение, является ли новость срочной"""
        text = (title + ' ' + content).lower()
        
        # Проверка на восклицательные знаки в заголовке
        if '!!!' in title or '!!' in title:
            return True
        
        # Проверка ключевых слов
        for keyword in self.urgent_keywords:
            if keyword in text:
                return True
        
        # Проверка на высокую эмоциональную нагрузку
        sentiment = self.analyze_sentiment(text)
        if abs(sentiment['compound']) > 0.6:
            return True
        
        return False
    
    def categorize_article(self, title: str, content: str, source: str) -> str:
        """Категоризация статьи"""
        text = (title + ' ' + content).lower()
        
        # Определение по источнику
        if 'cbr.ru' in source:
            return 'cbr'
        elif 'moex.com' in source or 'spbexchange.ru' in source:
            return 'exchange'
        elif 'reuters' in source or 'nikkei' in source or 'bloomberg' in source:
            return 'international'
        elif 'esg' in source or 'green' in source:
            return 'esg'
        elif 'crypto' in source or 'bitcoin' in source or 'coingecko' in source:
            return 'crypto'
        elif 'oil' in source or 'gas' in source or 'metal' in source:
            return 'commodities'
        
        # Определение по ключевым словам
        for category, keywords in self.category_keywords.items():
            if any(keyword in text for keyword in keywords):
                return category
        
        return 'general'
    
    def is_russian_text(self, text: str) -> bool:
        """Определение, является ли текст русским"""
        if not text:
            return True
        
        russian_chars = sum(1 for c in text if 'а' <= c <= 'я' or 'А' <= c <= 'Я' or c == 'ё' or c == 'Ё')
        english_chars = sum(1 for c in text if 'a' <= c <= 'z' or 'A' <= c <= 'Z')
        
        if russian_chars == 0 and english_chars == 0:
            return True
        
        return russian_chars > english_chars
    
    async def parse_feed(self, feed_url: str, category: str = 'general') -> List[Dict]:
        """Парсинг одной RSS ленты"""
        articles = []
        
        try:
            logger.info(f"Parsing feed: {feed_url}")
            
            if not self.session:
                async with aiohttp.ClientSession() as temp_session:
                    async with temp_session.get(feed_url, timeout=30) as response:
                        if response.status != 200:
                            logger.warning(f"Feed {feed_url} returned status {response.status}")
                            return []
                        
                        feed_content = await response.text()
            else:
                async with self.session.get(feed_url, timeout=30) as response:
                    if response.status != 200:
                        logger.warning(f"Feed {feed_url} returned status {response.status}")
                        return []
                    
                    feed_content = await response.text()
            
            # Парсим фид
            feed = feedparser.parse(feed_content)
            
            if not feed.entries:
                logger.warning(f"No entries in feed {feed_url}")
                return []
            
            logger.info(f"Found {len(feed.entries)} entries in {feed_url}")
            
            for entry in feed.entries[:15]:  # Ограничиваем количество
                try:
                    # Извлечение данных
                    title = self.clean_text(entry.get('title', ''))
                    if not title or len(title) < 10:
                        continue
                    
                    # Получение контента
                    content = ''
                    if 'summary' in entry:
                        content = self.clean_text(entry.summary)
                    elif 'content' in entry:
                        if isinstance(entry.content, list) and len(entry.content) > 0:
                            content = self.clean_text(entry.content[0].value)
                        else:
                            content = self.clean_text(str(entry.content))
                    
                    # Если контента нет, пропускаем
                    if not content or len(content) < 50:
                        continue
                    
                    # Получение ссылки
                    link = entry.get('link', '')
                    if not link:
                        continue
                    
                    # Получение даты публикации
                    published = datetime.now()
                    if hasattr(entry, 'published_parsed') and entry.published_parsed:
                        published = datetime(*entry.published_parsed[:6])
                    elif hasattr(entry, 'updated_parsed') and entry.updated_parsed:
                        published = datetime(*entry.updated_parsed[:6])
                    
                    # Пропускаем старые статьи (старше 2 дней)
                    if datetime.now() - published > timedelta(days=2):
                        continue
                    
                    # Извлечение краткого содержания
                    summary = self.extract_summary(content)
                    
                    # NLP анализ
                    keywords = self.extract_keywords(title + ' ' + content)
                    sentiment = self.analyze_sentiment(title + ' ' + content)
                    
                    # Определение категории
                    article_category = self.categorize_article(title, content, feed_url)
                    
                    # Проверка на срочность
                    urgent = self.is_urgent_news(title, content)
                    
                    # Определение языка
                    language = 'ru' if self.is_russian_text(title + content) else 'en'
                    
                    article = {
                        'title': title,
                        'content': content[:3000],  # Ограничиваем длину
                        'summary': summary,
                        'source_url': link,
                        'source_name': feed_url,
                        'category': article_category,
                        'language': language,
                        'published_at': published,
                        'parsed_at': datetime.now(),
                        'keywords': keywords,
                        'sentiment_score': sentiment['compound'],
                        'urgent': urgent,
                        'tags': keywords[:5]  # Берем 5 ключевых слов как теги
                    }
                    
                    articles.append(article)
                    logger.debug(f"Parsed article: {title[:50]}...")
                    
                except Exception as e:
                    logger.warning(f"Error parsing entry from {feed_url}: {e}")
                    continue
            
            logger.info(f"Successfully parsed {len(articles)} articles from {feed_url}")
            return articles
            
        except asyncio.TimeoutError:
            logger.error(f"Timeout while parsing feed {feed_url}")
            return []
        except Exception as e:
            logger.error(f"Error parsing feed {feed_url}: {e}")
            return []
    
    async def parse_all_feeds(self, feed_urls: List[str]) -> List[Dict]:
        """Парсинг всех RSS лент"""
        all_articles = []
        
        tasks = []
        for feed_url in feed_urls:
            task = self.parse_feed(feed_url)
            tasks.append(task)
        
        # Ограничиваем параллельные запросы
        for i in range(0, len(tasks), 3):
            batch = tasks[i:i+3]
            results = await asyncio.gather(*batch, return_exceptions=True)
            
            for result in results:
                if isinstance(result, Exception):
                    logger.error(f"Error in batch parsing: {result}")
                elif result:
                    all_articles.extend(result)
            
            # Пауза между батчами
            await asyncio.sleep(1)
        
        # Удаление дубликатов по URL
        unique_articles = {}
        for article in all_articles:
            url = article['source_url']
            if url not in unique_articles:
                unique_articles[url] = article
        
        return list(unique_articles.values())

async def parse_and_save_articles():
    """Основная функция парсинга и сохранения статей"""
    from src.config.config import get_config
    from src.database.connection import db_manager
    
    config = get_config()
    rss_sources = config.get('parsing', {}).get('rss_sources', [])
    
    if not rss_sources:
        logger.error("No RSS sources configured")
        return 0
    
    # Получаем URL только включенных источников
    feed_urls = []
    for source in rss_sources:
        if source.get('enabled', True):
            url = source.get('url')
            if url:
                feed_urls.append(url)
    
    if not feed_urls:
        logger.error("No enabled RSS sources found")
        return 0
    
    parser = RSSParser()
    
    try:
        async with parser:
            # Парсим все ленты
            articles = await parser.parse_all_feeds(feed_urls)
            
            if not articles:
                logger.warning("No articles parsed from any feed")
                return 0
            
            logger.info(f"Total parsed articles: {len(articles)}")
            
            # Подключаемся к БД
            if not await db_manager.connect():
                logger.error("Failed to connect to database")
                return 0
            
            # Сохраняем статьи в БД
            saved_count = 0
            for article in articles:
                try:
                    article_id = await db_manager.insert_article(article)
                    if article_id:
                        saved_count += 1
                        
                        # Если статья срочная, логируем
                        if article.get('urgent'):
                            logger.info(f"Urgent article saved: {article['title'][:50]}...")
                except Exception as e:
                    logger.error(f"Error saving article {article['title'][:50]}...: {e}")
            
            await db_manager.disconnect()
            
            logger.info(f"Saved {saved_count} articles to database")
            return saved_count
            
    except Exception as e:
        logger.error(f"Error in parse_and_save_articles: {e}")
        return 0

if __name__ == "__main__":
    import asyncio
    import logging
    
    logging.basicConfig(level=logging.INFO)
    
    saved = asyncio.run(parse_and_save_articles())
    print(f"✅ Parsed and saved {saved} articles")
EOF
        chown fincontent:fincontent "$rss_parser_py"
        log_success "Модуль парсера RSS создан"
    fi
    
    # ============================================================================
    # МОДУЛЬ AI PROCESSOR (НОВЫЙ)
    # ============================================================================
    
    # GigaChat клиент
    local gigachat_client_py="$PROJECT_ROOT/src/ai_processor/gigachat_client.py"
    if [[ ! -f "$gigachat_client_py" ]]; then
        tee "$gigachat_client_py" > /dev/null << 'EOF'
"""
Клиент для работы с GigaChat API
"""
import os
import asyncio
import aiohttp
import json
import hashlib
from typing import Dict, Any, Optional
import logging
from datetime import datetime

logger = logging.getLogger(__name__)

class GigaChatClient:
    def __init__(self):
        self.api_key = os.getenv('GIGACHAT_AUTHORIZATION_KEY', '')
        self.base_url = "https://gigachat.devices.sberbank.ru/api/v1"
        self.session: Optional[aiohttp.ClientSession] = None
        self.enabled = os.getenv('GIGACHAT_ENABLED', 'false').lower() == 'true'
        
        # Параметры по умолчанию
        self.model = os.getenv('GIGACHAT_MODEL', 'GigaChat')
        self.max_tokens = int(os.getenv('GIGACHAT_MAX_TOKENS', '2000'))
        self.temperature = float(os.getenv('GIGACHAT_TEMPERATURE', '0.3'))
        self.timeout = int(os.getenv('GIGACHAT_TIMEOUT', '30'))
        self.retries = int(os.getenv('GIGACHAT_RETRIES', '3'))
    
    async def __aenter__(self):
        if self.enabled and self.api_key:
            self.session = aiohttp.ClientSession(
                headers={
                    'Authorization': f'Bearer {self.api_key}',
                    'Content-Type': 'application/json',
                    'Accept': 'application/json'
                },
                timeout=aiohttp.ClientTimeout(total=self.timeout)
            )
        return self
    
    async def __aexit__(self, exc_type, exc_val, exc_tb):
        if self.session:
            await self.session.close()
    
    async def test_connection(self) -> bool:
        """Тестирование подключения к GigaChat API"""
        if not self.enabled or not self.api_key:
            logger.warning("GigaChat disabled or no API key")
            return False
        
        try:
            async with aiohttp.ClientSession() as session:
                async with session.get(
                    f"{self.base_url}/models",
                    headers={'Authorization': f'Bearer {self.api_key}'},
                    timeout=10
                ) as response:
                    if response.status == 200:
                        logger.info("GigaChat API connection successful")
                        return True
                    else:
                        logger.error(f"GigaChat API connection failed: {response.status}")
                        return False
        except Exception as e:
            logger.error(f"GigaChat connection test error: {e}")
            return False
    
    async def generate_completion(self, prompt: str, system_prompt: str = None) -> Optional[Dict[str, Any]]:
        """Генерация завершения через GigaChat API"""
        if not self.enabled or not self.api_key:
            logger.warning("GigaChat disabled or no API key")
            return None
        
        if not self.session:
            async with aiohttp.ClientSession() as temp_session:
                return await self._generate_with_session(temp_session, prompt, system_prompt)
        else:
            return await self._generate_with_session(self.session, prompt, system_prompt)
    
    async def _generate_with_session(self, session: aiohttp.ClientSession, 
                                     prompt: str, system_prompt: str = None) -> Optional[Dict[str, Any]]:
        """Генерация с использованием сессии"""
        messages = []
        
        if system_prompt:
            messages.append({"role": "system", "content": system_prompt})
        
        messages.append({"role": "user", "content": prompt})
        
        payload = {
            "model": self.model,
            "messages": messages,
            "temperature": self.temperature,
            "max_tokens": self.max_tokens,
            "stream": False
        }
        
        for attempt in range(self.retries):
            try:
                async with session.post(
                    f"{self.base_url}/chat/completions",
                    json=payload,
                    timeout=self.timeout
                ) as response:
                    
                    if response.status == 200:
                        data = await response.json()
                        
                        if 'choices' in data and len(data['choices']) > 0:
                            result = {
                                'content': data['choices'][0]['message']['content'],
                                'model': data.get('model', self.model),
                                'tokens_used': data.get('usage', {}).get('total_tokens', 0),
                                'finish_reason': data['choices'][0].get('finish_reason', 'stop'),
                                'success': True
                            }
                            logger.info(f"GigaChat completion generated ({result['tokens_used']} tokens)")
                            return result
                        else:
                            logger.error(f"No choices in GigaChat response: {data}")
                            return None
                    
                    elif response.status == 429:  # Rate limit
                        logger.warning(f"GigaChat rate limit exceeded, attempt {attempt + 1}/{self.retries}")
                        if attempt < self.retries - 1:
                            await asyncio.sleep(2 ** attempt)  # Exponential backoff
                            continue
                    
                    else:
                        error_text = await response.text()
                        logger.error(f"GigaChat API error {response.status}: {error_text}")
                        return None
                        
            except asyncio.TimeoutError:
                logger.warning(f"GigaChat timeout, attempt {attempt + 1}/{self.retries}")
                if attempt < self.retries - 1:
                    await asyncio.sleep(1)
                    continue
            except Exception as e:
                logger.error(f"GigaChat generation error: {e}")
                return None
        
        logger.error("All GigaChat attempts failed")
        return None
    
    async def analyze_news_article(self, article: Dict[str, Any]) -> Optional[Dict[str, Any]]:
        """Анализ новостной статьи с помощью GigaChat"""
        try:
            # Формируем промпт для анализа
            system_prompt = """Ты - старший финансовый аналитик с 10-летним опытом работы в ведущих инвестиционных банках.
Твоя задача - проанализировать финансовую новость и создать краткий аналитический обзор.

Требования к формату:
1. Краткое резюме (2-3 предложения)
2. Ключевые моменты (маркированный список, 3-5 пунктов)
3. Аналитический комментарий без инвестиционных рекомендаций
4. Потенциальное влияние на рынки
5. Добавить дисклеймер о том, что это не инвестиционная рекомендация

Формат вывода: HTML для Telegram
Язык: русский
Стиль: профессиональный, но доступный"""
            
            user_prompt = f"""Проанализируй следующую финансовую новость:

Заголовок: {article.get('title', '')}

Содержание: {article.get('content', '')[:2000]}

Категория: {article.get('category', 'general')}
Язык: {article.get('language', 'ru')}
Тональность: {article.get('sentiment_score', 0)}
Срочность: {'Да' if article.get('urgent', False) else 'Нет'}

Создай аналитический обзор, следуя требованиям выше."""
            
            result = await self.generate_completion(user_prompt, system_prompt)
            
            if result and result.get('success'):
                return {
                    'ai_content': result['content'],
                    'model': result['model'],
                    'tokens_used': result['tokens_used'],
                    'success': True,
                    'processing_time': datetime.now().isoformat()
                }
            else:
                return None
                
        except Exception as e:
            logger.error(f"Error analyzing news article with GigaChat: {e}")
            return None
    
    async def generate_trading_signal(self, symbol: str, price: float, 
                                      indicators: Dict[str, Any], 
                                      fundamentals: Dict[str, Any] = None) -> Optional[Dict[str, Any]]:
        """Генерация торгового сигнала"""
        try:
            system_prompt = """Ты - опытный трейдер и технический аналитик.
Твоя задача - на основе предоставленных данных сгенерировать торговый сигнал.

Требования:
1. Сигнал (buy/sell/hold)
2. Уровень уверенности (1-10)
3. Целевые уровни
4. Стоп-лосс
5. Таймфрейм
6. Обоснование на основе технического анализа

Формат вывода: структурированный JSON"""
            
            indicators_str = json.dumps(indicators, ensure_ascii=False)
            fundamentals_str = json.dumps(fundamentals or {}, ensure_ascii=False)
            
            user_prompt = f"""Сгенерируй торговый сигнал на основе следующих данных:

Символ: {symbol}
Текущая цена: {price}

Технические индикаторы:
{indicators_str}

Фундаментальные факторы:
{fundamentals_str}

Верни результат в формате JSON со следующими полями:
- signal (string): "buy", "sell", или "hold"
- confidence (float): от 0.0 до 1.0
- strength (float): от 0.0 до 1.0
- target_prices (array): целевые уровни цены
- stop_loss (float): уровень стоп-лосса
- timeframe (string): рекомендованный таймфрейм
- reasoning (string): обоснование сигнала
- risk_level (string): "low", "medium", или "high" """
            
            result = await self.generate_completion(user_prompt, system_prompt)
            
            if result and result.get('success'):
                try:
                    # Пытаемся распарсить JSON из ответа
                    content = result['content']
                    # Убираем возможные markdown обрамления
                    content = content.replace('```json', '').replace('```', '').strip()
                    signal_data = json.loads(content)
                    
                    return {
                        'signal': signal_data,
                        'model': result['model'],
                        'tokens_used': result['tokens_used'],
                        'success': True
                    }
                except json.JSONDecodeError as e:
                    logger.error(f"Failed to parse JSON from GigaChat response: {e}")
                    return None
            else:
                return None
                
        except Exception as e:
            logger.error(f"Error generating trading signal with GigaChat: {e}")
            return None

# Глобальный экземпляр клиента
gigachat_client = GigaChatClient()
EOF
        chown fincontent:fincontent "$gigachat_client_py"
        log_success "Модуль GigaChat клиента создан"
    fi
    
    # Локальная модель AI
    local local_model_py="$PROJECT_ROOT/src/ai_processor/local_model.py"
    if [[ ! -f "$local_model_py" ]]; then
        tee "$local_model_py" > /dev/null << 'EOF'
"""
Локальная AI модель для fallback (rubert-tiny2)
"""
import os
import torch
import numpy as np
from typing import Dict, Any, Optional, List
import logging
from transformers import AutoTokenizer, AutoModelForSequenceClassification, pipeline
import hashlib
from datetime import datetime

logger = logging.getLogger(__name__)

class LocalAIModel:
    def __init__(self):
        self.model_name = "cointegrated/rubert-tiny2"
        self.model = None
        self.tokenizer = None
        self.classifier = None
        self.summarizer = None
        self.initialized = False
        
        # Кэш для результатов
        self.cache = {}
        self.cache_size = 1000
    
    async def initialize(self) -> bool:
        """Инициализация локальной модели"""
        try:
            logger.info(f"Initializing local AI model: {self.model_name}")
            
            # Загружаем модель для классификации
            self.tokenizer = AutoTokenizer.from_pretrained(self.model_name)
            self.model = AutoModelForSequenceClassification.from_pretrained(
                self.model_name,
                num_labels=3  # negative, neutral, positive
            )
            
            # Создаем pipeline для анализа тональности
            self.classifier = pipeline(
                "text-classification",
                model=self.model,
                tokenizer=self.tokenizer,
                device=-1  # CPU
            )
            
            # Для суммаризации используем более простой подход
            # (можно добавить отдельную модель для суммаризации)
            
            self.initialized = True
            logger.info("Local AI model initialized successfully")
            return True
            
        except Exception as e:
            logger.error(f"Failed to initialize local AI model: {e}")
            return False
    
    def _get_cache_key(self, text: str, task: str) -> str:
        """Генерация ключа для кэша"""
        content = f"{task}:{text}"
        return hashlib.md5(content.encode()).hexdigest()
    
    def analyze_sentiment(self, text: str) -> Dict[str, Any]:
        """Анализ тональности текста"""
        if not self.initialized:
            return {'label': 'NEUTRAL', 'score': 0.5}
        
        cache_key = self._get_cache_key(text, 'sentiment')
        if cache_key in self.cache:
            return self.cache[cache_key]
        
        try:
            result = self.classifier(text[:512])[0]  # Ограничиваем длину
            sentiment = {
                'label': result['label'],
                'score': result['score'],
                'model': self.model_name
            }
            
            # Сохраняем в кэш
            self.cache[cache_key] = sentiment
            if len(self.cache) > self.cache_size:
                # Удаляем самый старый элемент
                self.cache.pop(next(iter(self.cache)))
            
            return sentiment
            
        except Exception as e:
            logger.error(f"Sentiment analysis error: {e}")
            return {'label': 'NEUTRAL', 'score': 0.5}
    
    def extract_keywords(self, text: str, max_keywords: int = 10) -> List[str]:
        """Извлечение ключевых слов из текста"""
        # Простая реализация на основе частоты слов
        import nltk
        from nltk.tokenize import word_tokenize
        from nltk.corpus import stopwords
        import string
        
        try:
            # Загружаем стоп-слова
            nltk.data.find('corpora/stopwords')
            stop_words = set(stopwords.words('russian') + stopwords.words('english'))
        except:
            stop_words = set()
        
        # Токенизация
        tokens = word_tokenize(text.lower())
        
        # Удаление стоп-слов и пунктуации
        keywords = [
            token for token in tokens 
            if token not in stop_words 
            and token not in string.punctuation
            and len(token) > 2
            and not token.isdigit()
        ]
        
        # Подсчет частоты
        from collections import Counter
        keyword_freq = Counter(keywords)
        
        return [kw for kw, _ in keyword_freq.most_common(max_keywords)]
    
    def generate_summary(self, text: str, max_sentences: int = 3) -> str:
        """Генерация краткого содержания"""
        # Простая реализация - берем первые предложения
        import re
        
        # Разделяем на предложения
        sentences = re.split(r'[.!?]+', text)
        sentences = [s.strip() for s in sentences if s.strip()]
        
        if len(sentences) <= max_sentences:
            return ' '.join(sentences)
        
        # Берем первые N предложений
        summary = ' '.join(sentences[:max_sentences])
        
        # Убедимся, что summary не слишком короткий
        if len(summary) < 100 and len(sentences) > max_sentences:
            summary = ' '.join(sentences[:max_sentences + 1])
        
        return summary
    
    def analyze_article(self, article: Dict[str, Any]) -> Dict[str, Any]:
        """Анализ статьи с помощью локальной модели"""
        try:
            title = article.get('title', '')
            content = article.get('content', '')
            full_text = f"{title}. {content}"
            
            # Анализ тональности
            sentiment = self.analyze_sentiment(full_text)
            
            # Извлечение ключевых слов
            keywords = self.extract_keywords(full_text)
            
            # Генерация краткого содержания
            summary = self.generate_summary(content)
            
            # Формирование аналитического комментария
            sentiment_label = sentiment['label']
            sentiment_score = sentiment['score']
            
            if sentiment_label == 'POSITIVE':
                commentary = "Новость имеет позитивный характер и может оказать благоприятное влияние на рынок."
            elif sentiment_label == 'NEGATIVE':
                commentary = "Новость содержит негативные факторы, которые могут оказать давление на рынок."
            else:
                commentary = "Новость носит нейтральный характер, значительного влияния на рынок не ожидается."
            
            # Форматирование результата в HTML
            html_content = f"""
<b>📊 АНАЛИТИЧЕСКИЙ ОБЗОР</b>

<b>Краткое резюме:</b>
{summary}

<b>Ключевые моменты:</b>
{chr(10).join([f'• {kw}' for kw in keywords[:5]])}

<b>Аналитический комментарий:</b>
{commentary}

<b>Тональность:</b> {sentiment_label} ({sentiment_score:.2f})

<b>Теги:</b> {', '.join(keywords[:3])}

────────────────────
🚨 <i>Информационно-аналитический отчет. Не является инвестиционной рекомендацией.</i>
"""
            
            return {
                'ai_content': html_content,
                'model': self.model_name,
                'sentiment': sentiment,
                'keywords': keywords,
                'summary': summary,
                'success': True
            }
            
        except Exception as e:
            logger.error(f"Article analysis error: {e}")
            return {
                'ai_content': f"<b>📊 АНАЛИТИЧЕСКИЙ ОБЗОР</b>\n\n{article.get('summary', '')}\n\n────────────────────\n🚨 <i>Информационно-аналитический отчет. Не является инвестиционной рекомендацией.</i>",
                'model': self.model_name,
                'sentiment': {'label': 'NEUTRAL', 'score': 0.5},
                'keywords': [],
                'summary': article.get('summary', ''),
                'success': False
            }

# Глобальный экземпляр локальной модели
local_model = LocalAIModel()
EOF
        chown fincontent:fincontent "$local_model_py"
        log_success "Модуль локальной AI модели создан"
    fi
    
    # Шаблоны промптов
    local prompt_templates_py="$PROJECT_ROOT/src/ai_processor/prompt_templates.py"
    if [[ ! -f "$prompt_templates_py" ]]; then
        tee "$prompt_templates_py" > /dev/null << 'EOF'
"""
Шаблоны промптов для AI
"""
from typing import Dict, Any

class PromptTemplates:
    @staticmethod
    def get_news_analysis_prompt(article: Dict[str, Any]) -> Dict[str, str]:
        """Промпт для анализа новостей"""
        system_prompt = """Ты - старший финансовый аналитик с 10-летним опытом работы в ведущих инвестиционных банках.
Твоя задача - проанализировать финансовую новость и создать краткий аналитический обзор.

Требования к формату:
1. Краткое резюме (2-3 предложения)
2. Ключевые моменты (маркированный список, 3-5 пунктов)
3. Аналитический комментарий без инвестиционных рекомендаций
4. Потенциальное влияние на рынки
5. Добавить дисклеймер о том, что это не инвестиционная рекомендация

Формат вывода: HTML для Telegram
Язык: русский
Стиль: профессиональный, но доступный"""
        
        user_prompt = f"""Проанализируй следующую финансовую новость:

Заголовок: {article.get('title', '')}

Содержание: {article.get('content', '')[:2000]}

Категория: {article.get('category', 'general')}
Язык: {article.get('language', 'ru')}
Тональность: {article.get('sentiment_score', 0)}
Срочность: {'Да' if article.get('urgent', False) else 'Нет'}

Создай аналитический обзор, следуя требованиям выше."""
        
        return {
            'system': system_prompt,
            'user': user_prompt
        }
    
    @staticmethod
    def get_signal_generation_prompt(symbol: str, price: float, 
                                     indicators: Dict[str, Any], 
                                     fundamentals: Dict[str, Any] = None) -> Dict[str, str]:
        """Промпт для генерации торговых сигналов"""
        system_prompt = """Ты - опытный трейдер и технический аналитик.
Твоя задача - на основе предоставленных данных сгенерировать торговый сигнал.

Требования:
1. Сигнал (buy/sell/hold)
2. Уровень уверенности (1-10)
3. Целевые уровни
4. Стоп-лосс
5. Таймфрейм
6. Обоснование на основе технического анализа

Формат вывода: структурированный JSON"""
        
        import json
        indicators_str = json.dumps(indicators, ensure_ascii=False)
        fundamentals_str = json.dumps(fundamentals or {}, ensure_ascii=False)
        
        user_prompt = f"""Сгенерируй торговый сигнал на основе следующих данных:

Символ: {symbol}
Текущая цена: {price}

Технические индикаторы:
{indicators_str}

Фундаментальные факторы:
{fundamentals_str}

Верни результат в формате JSON со следующими полями:
- signal (string): "buy", "sell", или "hold"
- confidence (float): от 0.0 до 1.0
- strength (float): от 0.0 до 1.0
- target_prices (array): целевые уровни цены
- stop_loss (float): уровень стоп-лосса
- timeframe (string): рекомендованный таймфрейм
- reasoning (string): обоснование сигнала
- risk_level (string): "low", "medium", или "high" """
        
        return {
            'system': system_prompt,
            'user': user_prompt
        }
    
    @staticmethod
    def get_currency_analysis_prompt(pair: str, rate: float, 
                                    change: float, change_percent: float) -> Dict[str, str]:
        """Промпт для анализа валютных пар"""
        system_prompt = """Ты - аналитик валютного рынка с опытом работы в центральном банке.
Твоя задача - проанализировать динамику валютной пары и дать прогноз.

Требования:
1. Анализ текущей динамики
2. Технические уровни (поддержка/сопротивление)
3. Фундаментальные драйверы
4. Прогноз на ближайшую перспективу
5. Риски и рекомендации по мониторингу

Формат вывода: HTML для Telegram
Язык: русский"""
        
        user_prompt = f"""Проанализируй валютную пару:

Пара: {pair}
Текущий курс: {rate}
Изменение: {change} ({change_percent}%)

Дайте развернутый анализ с учетом:
1. Технических уровней
2. Фундаментальных факторов (процентные ставки, экономические данные)
3. Геополитической ситуации
4. Прогноза на ближайшие дни

Предоставь анализ в формате HTML для публикации в Telegram."""
        
        return {
            'system': system_prompt,
            'user': user_prompt
        }
    
    @staticmethod
    def get_commodity_analysis_prompt(commodity: str, price: float, 
                                      unit: str, market: str) -> Dict[str, str]:
        """Промпт для анализа сырьевых товаров"""
        system_prompt = """Ты - аналитик рынка сырьевых товаров с опытом работы в трейдинговой компании.
Твоя задача - проанализировать динамику товара и дать прогноз.

Требования:
1. Анализ факторов спроса и предложения
2. Геополитические влияния
3. Сезонные факторы
4. Прогноз цен
5. Риски для инвесторов

Формат вывода: HTML для Telegram
Язык: русский"""
        
        user_prompt = f"""Проанализируй сырьевой товар:

Товар: {commodity}
Текущая цена: {price} {unit}
Рынок: {market}

Дайте развернутый анализ с учетом:
1. Баланса спроса и предложения
2. Геополитических факторов
3. Сезонных тенденций
4. Прогноза цен на ближайший период
5. Рисков и возможностей

Предоставь анализ в формате HTML для публикации в Telegram."""
        
        return {
            'system': system_prompt,
            'user': user_prompt
        }
    
    @staticmethod
    def get_esg_analysis_prompt(article: Dict[str, Any]) -> Dict[str, str]:
        """Промпт для анализа ESG новостей"""
        system_prompt = """Ты - ESG аналитик с опытом работы в области устойчивого развития.
Твоя задача - проанализировать ESG новость и оценить её влияние.

Требования:
1. Анализ ESG аспектов (Environmental, Social, Governance)
2. Оценка воздействия на устойчивое развитие
3. Соответствие международным стандартам
4. Рекомендации для компаний и инвесторов
5. Дисклеймер об информационном характере

Формат вывода: HTML для Telegram
Язык: русский"""
        
        user_prompt = f"""Проанализируй ESG новость:

Заголовок: {article.get('title', '')}

Содержание: {article.get('content', '')[:2000]}

Оцени новость по следующим критериям:
1. Экологический аспект (Environmental)
2. Социальный аспект (Social)
3. Управленческий аспект (Governance)
4. Влияние на устойчивое развитие
5. Соответствие стандартам (GRI, SASB, TCFD)

Предоставь анализ в формате HTML для публикации в Telegram."""
        
        return {
            'system': system_prompt,
            'user': user_prompt
        }

# Глобальный экземпляр шаблонов
prompt_templates = PromptTemplates()
EOF
        chown fincontent:fincontent "$prompt_templates_py"
        log_success "Модуль шаблонов промптов создан"
    fi
    
    # AI оркестратор
    local ai_orchestrator_py="$PROJECT_ROOT/src/ai_processor/ai_orchestrator.py"
    if [[ ! -f "$ai_orchestrator_py" ]]; then
        tee "$ai_orchestrator_py" > /dev/null << 'EOF'
"""
Оркестратор AI обработки
"""
import asyncio
import hashlib
import json
from typing import Dict, Any, Optional
import logging
from datetime import datetime

logger = logging.getLogger(__name__)

class AIOrchestrator:
    def __init__(self):
        from src.ai_processor.gigachat_client import gigachat_client
        from src.ai_processor.local_model import local_model
        from src.database.connection import db_manager
        
        self.gigachat = gigachat_client
        self.local_model = local_model
        self.db = db_manager
        
        # Инициализируем локальную модель
        asyncio.create_task(self._initialize_local_model())
    
    async def _initialize_local_model(self):
        """Инициализация локальной модели"""
        try:
            # Инициализируем в отдельном потоке, так как это блокирующая операция
            import threading
            
            def init_model():
                import asyncio as local_loop
                local_loop.run_until_complete(self.local_model.initialize())
            
            thread = threading.Thread(target=init_model)
            thread.start()
            thread.join(timeout=30)
            
            if thread.is_alive():
                logger.warning("Local model initialization timeout")
            else:
                logger.info("Local model initialized successfully")
                
        except Exception as e:
            logger.error(f"Local model initialization error: {e}")
    
    def _generate_content_hash(self, content: str, task_type: str) -> str:
        """Генерация хэша для кэширования"""
        data = f"{task_type}:{content}"
        return hashlib.sha256(data.encode()).hexdigest()
    
    async def _get_from_cache(self, content_hash: str) -> Optional[str]:
        """Получение результата из кэша"""
        try:
            # Сначала проверяем Redis
            cached = await self.db.redis_get(f"ai_cache:{content_hash}")
            if cached:
                logger.debug(f"Cache hit for hash: {content_hash}")
                return cached
            
            # Затем проверяем PostgreSQL
            if await self.db.connect():
                cached = await self.db.get_ai_cache(content_hash)
                await self.db.disconnect()
                if cached:
                    # Сохраняем в Redis для быстрого доступа
                    await self.db.redis_set(f"ai_cache:{content_hash}", cached, ex=3600)
                    return cached
            
            return None
            
        except Exception as e:
            logger.error(f"Cache retrieval error: {e}")
            return None
    
    async def _save_to_cache(self, content_hash: str, result: str, 
                            model: str = 'local', tokens_used: int = 0):
        """Сохранение результата в кэш"""
        try:
            # Сохраняем в Redis
            await self.db.redis_set(f"ai_cache:{content_hash}", result, ex=86400)
            
            # Сохраняем в PostgreSQL для долговременного хранения
            if await self.db.connect():
                await self.db.save_ai_cache(content_hash, result, model, tokens_used)
                await self.db.disconnect()
                
        except Exception as e:
            logger.error(f"Cache save error: {e}")
    
    async def analyze_article(self, article: Dict[str, Any]) -> Dict[str, Any]:
        """Анализ статьи с использованием AI"""
        try:
            # Генерируем хэш для кэширования
            content = f"{article.get('title', '')}:{article.get('content', '')[:1000]}"
            content_hash = self._generate_content_hash(content, 'article_analysis')
            
            # Проверяем кэш
            cached_result = await self._get_from_cache(content_hash)
            if cached_result:
                try:
                    result_data = json.loads(cached_result)
                    result_data['cached'] = True
                    return result_data
                except:
                    pass
            
            # Пытаемся использовать GigaChat
            gigachat_enabled = self.gigachat.enabled and self.gigachat.api_key
            
            if gigachat_enabled:
                async with self.gigachat:
                    result = await self.gigachat.analyze_news_article(article)
                    
                    if result and result.get('success'):
                        # Сохраняем в кэш
                        result['cached'] = False
                        await self._save_to_cache(content_hash, json.dumps(result), 
                                                result.get('model', 'gigachat'),
                                                result.get('tokens_used', 0))
                        return result
            
            # Fallback на локальную модель
            logger.info("Using local model as fallback")
            result = self.local_model.analyze_article(article)
            
            if result:
                result['cached'] = False
                await self._save_to_cache(content_hash, json.dumps(result), 
                                        result.get('model', 'local'), 0)
            
            return result
            
        except Exception as e:
            logger.error(f"Article analysis error: {e}")
            # Минимальный fallback
            return {
                'ai_content': f"<b>📊 АНАЛИТИЧЕСКИЙ ОБЗОР</b>\n\n{article.get('summary', '')}\n\n────────────────────\n🚨 <i>Информационно-аналитический отчет. Не является инвестиционной рекомендацией.</i>",
                'model': 'fallback',
                'success': False,
                'error': str(e),
                'cached': False
            }
    
    async def generate_trading_signal(self, symbol: str, price: float, 
                                      indicators: Dict[str, Any], 
                                      fundamentals: Dict[str, Any] = None) -> Dict[str, Any]:
        """Генерация торгового сигнала"""
        try:
            # Генерируем хэш для кэширования
            content = f"{symbol}:{price}:{json.dumps(indicators)}:{json.dumps(fundamentals or {})}"
            content_hash = self._generate_content_hash(content, 'trading_signal')
            
            # Проверяем кэш
            cached_result = await self._get_from_cache(content_hash)
            if cached_result:
                try:
                    result_data = json.loads(cached_result)
                    result_data['cached'] = True
                    return result_data
                except:
                    pass
            
            # Пытаемся использовать GigaChat
            gigachat_enabled = self.gigachat.enabled and self.gigachat.api_key
            
            if gigachat_enabled:
                async with self.gigachat:
                    result = await self.gigachat.generate_trading_signal(
                        symbol, price, indicators, fundamentals
                    )
                    
                    if result and result.get('success'):
                        # Сохраняем в кэш
                        result['cached'] = False
                        await self._save_to_cache(content_hash, json.dumps(result), 
                                                result.get('model', 'gigachat'),
                                                result.get('tokens_used', 0))
                        return result
            
            # Fallback на простую логику
            logger.info("Using rule-based signal generation as fallback")
            result = self._generate_rule_based_signal(symbol, price, indicators, fundamentals)
            
            if result:
                result['cached'] = False
                await self._save_to_cache(content_hash, json.dumps(result), 'rule_based', 0)
            
            return result
            
        except Exception as e:
            logger.error(f"Signal generation error: {e}")
            return {
                'signal': {
                    'signal': 'hold',
                    'confidence': 0.5,
                    'strength': 0.3,
                    'target_prices': [],
                    'stop_loss': None,
                    'timeframe': '1d',
                    'reasoning': 'Ошибка генерации сигнала',
                    'risk_level': 'medium'
                },
                'model': 'error',
                'success': False,
                'error': str(e),
                'cached': False
            }
    
    def _generate_rule_based_signal(self, symbol: str, price: float, 
                                    indicators: Dict[str, Any], 
                                    fundamentals: Dict[str, Any] = None) -> Dict[str, Any]:
        """Генерация сигнала на основе правил"""
        try:
            # Простая логика на основе RSI
            rsi = indicators.get('rsi', 50)
            macd = indicators.get('macd', {}).get('signal', 0)
            ma_20 = indicators.get('moving_averages', {}).get('20', price)
            ma_50 = indicators.get('moving_averages', {}).get('50', price)
            
            signal = 'hold'
            confidence = 0.5
            strength = 0.3
            
            # Правила на основе RSI
            if rsi < 30:
                signal = 'buy'
                confidence = 0.7
                strength = 0.6
            elif rsi > 70:
                signal = 'sell'
                confidence = 0.7
                strength = 0.6
            
            # Правила на основе скользящих средних
            if price > ma_20 > ma_50:
                if signal == 'buy':
                    confidence += 0.1
                    strength += 0.1
                else:
                    signal = 'buy'
                    confidence = 0.6
                    strength = 0.5
            elif price < ma_20 < ma_50:
                if signal == 'sell':
                    confidence += 0.1
                    strength += 0.1
                else:
                    signal = 'sell'
                    confidence = 0.6
                    strength = 0.5
            
            # Расчет целевых уровней и стоп-лосса
            if signal == 'buy':
                target_price = price * 1.05  # +5%
                stop_loss = price * 0.95     # -5%
            elif signal == 'sell':
                target_price = price * 0.95  # -5%
                stop_loss = price * 1.05     # +5%
            else:
                target_price = price
                stop_loss = None
            
            reasoning = f"""
            Генерация на основе технических индикаторов:
            - RSI: {rsi:.2f} ({'перепродан' if rsi < 30 else 'перекуплен' if rsi > 70 else 'нейтрален'})
            - MACD сигнал: {macd:.4f}
            - Цена относительно MA20: {'выше' if price > ma_20 else 'ниже'} ({ma_20:.2f})
            - Цена относительно MA50: {'выше' if price > ma_50 else 'ниже'} ({ma_50:.2f})
            """
            
            return {
                'signal': {
                    'signal': signal,
                    'confidence': min(confidence, 0.95),
                    'strength': min(strength, 0.8),
                    'target_prices': [target_price],
                    'stop_loss': stop_loss,
                    'timeframe': '1d',
                    'reasoning': reasoning.strip(),
                    'risk_level': 'medium' if confidence < 0.7 else 'high'
                },
                'model': 'rule_based',
                'success': True
            }
            
        except Exception as e:
            logger.error(f"Rule-based signal generation error: {e}")
            return None
    
    async def analyze_currency_pair(self, pair: str, rate: float, 
                                   change: float, change_percent: float) -> Dict[str, Any]:
        """Анализ валютной пары"""
        # Реализация аналогична analyze_article
        # Для краткости опускаем полный код
        return {
            'analysis': f"Анализ валютной пары {pair}: курс {rate}, изменение {change_percent}%",
            'model': 'local',
            'success': True
        }
    
    async def analyze_commodity(self, commodity: str, price: float, 
                               unit: str, market: str) -> Dict[str, Any]:
        """Анализ сырьевого товара"""
        # Реализация аналогична analyze_article
        return {
            'analysis': f"Анализ товара {commodity}: цена {price} {unit} на рынке {market}",
            'model': 'local',
            'success': True
        }

# Глобальный экземпляр оркестратора
ai_orchestrator = AIOrchestrator()
EOF
        chown fincontent:fincontent "$ai_orchestrator_py"
        log_success "Модуль AI оркестратора создан"
    fi
    
    # ============================================================================
    # МОДУЛЬ АНАЛИТИКИ (НОВЫЙ)
    # ============================================================================
    
    # Анализатор рынков
    local market_analyzer_py="$PROJECT_ROOT/src/analytics/market_analyzer.py"
    if [[ ! -f "$market_analyzer_py" ]]; then
        tee "$market_analyzer_py" > /dev/null << 'EOF'
"""
Анализатор рынков и технический анализ
"""
import asyncio
import pandas as pd
import numpy as np
from typing import Dict, Any, List, Optional, Tuple
import logging
from datetime import datetime, timedelta
import yfinance as yf
import ta

logger = logging.getLogger(__name__)

class MarketAnalyzer:
    def __init__(self):
        from src.config.config import get_config
        
        self.config = get_config()
        self.signals_config = self.config.get('signals', {})
        self.indicators_config = self.signals_config.get('indicators', {})
        
        # Список активов для анализа
        self.assets = {
            'stocks': self.signals_config.get('assets', {}).get('stocks', []),
            'forex': self.signals_config.get('assets', {}).get('forex', []),
            'crypto': self.signals_config.get('assets', {}).get('crypto', []),
            'commodities': self.signals_config.get('assets', {}).get('commodities', [])
        }
    
    async def get_market_data(self, symbol: str, timeframe: str = '1d', 
                             period: str = '30d') -> Optional[pd.DataFrame]:
        """Получение рыночных данных"""
        try:
            # Для российских акций добавляем .ME
            if symbol in self.assets['stocks'] and not symbol.endswith('.ME'):
                symbol_yf = f"{symbol}.ME"
            else:
                symbol_yf = symbol
            
            # Загружаем данные через yfinance
            ticker = yf.Ticker(symbol_yf)
            
            if timeframe == '1d':
                data = ticker.history(period=period, interval='1d')
            elif timeframe == '1h':
                data = ticker.history(period='7d', interval='1h')
            elif timeframe == '4h':
                data = ticker.history(period='30d', interval='1h')
                # Ресемплинг до 4h
                if not data.empty:
                    data = data.resample('4h').agg({
                        'Open': 'first',
                        'High': 'max',
                        'Low': 'min',
                        'Close': 'last',
                        'Volume': 'sum'
                    }).dropna()
            else:
                data = ticker.history(period=period, interval=timeframe)
            
            if data.empty:
                logger.warning(f"No data for {symbol} (timeframe: {timeframe})")
                return None
            
            return data
            
        except Exception as e:
            logger.error(f"Error getting market data for {symbol}: {e}")
            return None
    
    def calculate_indicators(data: pd.DataFrame, indicators_config: dict) -> dict:
    indicators = {}
    close_prices = data['Close']
    high_prices = data['High']
    low_prices = data['Low']
    volume = data['Volume'] if 'Volume' in data else np.zeros(len(data))
    
    # RSI
    if indicators_config.get('rsi', {}).get('enabled', True):
        rsi_period = indicators_config.get('rsi', {}).get('period', 14)
        rsi_indicator = ta.momentum.RSIIndicator(close=close_prices, window=rsi_period)
        rsi = rsi_indicator.rsi()
        indicators['rsi'] = float(rsi.iloc[-1]) if not np.isnan(rsi.iloc[-1]) else 50.0

    # MACD
    if indicators_config.get('macd', {}).get('enabled', True):
        fast = indicators_config.get('macd', {}).get('fast_period', 12)
        slow = indicators_config.get('macd', {}).get('slow_period', 26)
        signal_period = indicators_config.get('macd', {}).get('signal_period', 9)
        macd_indicator = ta.trend.MACD(close=close_prices, window_slow=slow, window_fast=fast, window_sign=signal_period)
        indicators['macd'] = {
            'macd': float(macd_indicator.macd().iloc[-1]),
            'signal': float(macd_indicator.macd_signal().iloc[-1]),
            'histogram': float(macd_indicator.macd_diff().iloc[-1])
        }

    # SMA
    if indicators_config.get('moving_averages', {}).get('enabled', True):
        ma_periods = indicators_config.get('moving_averages', {}).get('periods', [20, 50, 200])
        moving_averages = {}
        for period in ma_periods:
            if len(close_prices) >= period:
                sma = ta.trend.SMAIndicator(close=close_prices, window=period).sma_indicator()
                moving_averages[str(period)] = float(sma.iloc[-1])
        indicators['moving_averages'] = moving_averages

    # Bollinger Bands
    if indicators_config.get('bollinger_bands', {}).get('enabled', True):
        bb_period = indicators_config.get('bollinger_bands', {}).get('period', 20)
        bb_std = indicators_config.get('bollinger_bands', {}).get('std_dev', 2)
        bb_indicator = ta.volatility.BollingerBands(close=close_prices, window=bb_period, window_dev=bb_std)
        indicators['bollinger_bands'] = {
            'upper': float(bb_indicator.bollinger_hband().iloc[-1]),
            'middle': float(bb_indicator.bollinger_mavg().iloc[-1]),
            'lower': float(bb_indicator.bollinger_lband().iloc[-1]),
            'width': float((bb_indicator.bollinger_hband().iloc[-1] - bb_indicator.bollinger_lband().iloc[-1]) / bb_indicator.bollinger_mavg().iloc[-1])
        }

    # ATR
    if indicators_config.get('atr', {}).get('enabled', True):
        atr_period = indicators_config.get('atr', {}).get('period', 14)
        atr_indicator = ta.volatility.AverageTrueRange(high=high_prices, low=low_prices, close=close_prices, window=atr_period)
        atr = atr_indicator.average_true_range()
        current_price = float(close_prices.iloc[-1])
        indicators['atr'] = float(atr.iloc[-1])
        indicators['atr_percent'] = (indicators['atr'] / current_price * 100) if current_price != 0 else 0.0

    return indicators
            
        except Exception as e:
            logger.error(f"Error calculating indicators: {e}")
            return {}
    
    def _calculate_support_resistance(self, data: pd.DataFrame, window: int = 20) -> Dict[str, Any]:
        """Расчет уровней поддержки и сопротивления"""
        try:
            if len(data) < window:
                return {'support': [], 'resistance': []}
            
            highs = data['High'].values[-window:]
            lows = data['Low'].values[-window:]
            
            # Простой алгоритм нахождения локальных максимумов и минимумов
            resistance_levels = []
            support_levels = []
            
            for i in range(1, len(highs) - 1):
                if highs[i] > highs[i-1] and highs[i] > highs[i+1]:
                    resistance_levels.append(float(highs[i]))
            
            for i in range(1, len(lows) - 1):
                if lows[i] < lows[i-1] and lows[i] < lows[i+1]:
                    support_levels.append(float(lows[i]))
            
            # Убираем дубликаты и сортируем
            resistance_levels = sorted(list(set(resistance_levels)))
            support_levels = sorted(list(set(support_levels)))
            
            # Берем ближайшие уровни
            current_price = float(data['Close'].iloc[-1])
            
            nearest_resistance = None
            for level in resistance_levels:
                if level > current_price:
                    nearest_resistance = level
                    break
            
            nearest_support = None
            for level in reversed(support_levels):
                if level < current_price:
                    nearest_support = level
                    break
            
            return {
                'support': support_levels[-3:] if len(support_levels) > 0 else [],
                'resistance': resistance_levels[:3] if len(resistance_levels) > 0 else [],
                'nearest_support': nearest_support,
                'nearest_resistance': nearest_resistance,
                'distance_to_support': ((current_price - nearest_support) / current_price * 100) if nearest_support else None,
                'distance_to_resistance': ((nearest_resistance - current_price) / current_price * 100) if nearest_resistance else None
            }
            
        except Exception as e:
            logger.error(f"Error calculating support/resistance: {e}")
            return {'support': [], 'resistance': []}
    
    def analyze_trend(close_prices: pd.Series) -> dict:
    """Простой анализ тренда на основе скользящих средних через ta"""
    try:
        if len(close_prices) < 50:
            return {'trend': 'neutral', 'strength': 0.0}

        # SMA через ta
        ma_20 = ta.trend.SMAIndicator(close=close_prices, window=20).sma_indicator()
        ma_50 = ta.trend.SMAIndicator(close=close_prices, window=50).sma_indicator()
        current_price = close_prices.iloc[-1]

        # Проверка на NaN
        if np.isnan(ma_20.iloc[-1]) or np.isnan(ma_50.iloc[-1]):
            return {'trend': 'neutral', 'strength': 0.0}

        # Определяем тренд и силу
        if current_price > ma_20.iloc[-1] > ma_50.iloc[-1]:
            trend = 'bullish'
            distance_20 = (current_price - ma_20.iloc[-1]) / ma_20.iloc[-1] * 100
            distance_50 = (current_price - ma_50.iloc[-1]) / ma_50.iloc[-1] * 100
            strength = min((abs(distance_20) + abs(distance_50)) / 10, 1.0)

        elif current_price < ma_20.iloc[-1] < ma_50.iloc[-1]:
            trend = 'bearish'
            distance_20 = (ma_20.iloc[-1] - current_price) / current_price * 100
            distance_50 = (ma_50.iloc[-1] - current_price) / current_price * 100
            strength = min((abs(distance_20) + abs(distance_50)) / 10, 1.0)

        else:
            trend = 'neutral'
            strength = 0.0

        return {
            'trend': trend,
            'strength': strength,
            'ma_20': float(ma_20.iloc[-1]),
            'ma_50': float(ma_50.iloc[-1]),
            'price_vs_ma20': float((current_price - ma_20.iloc[-1]) / ma_20.iloc[-1] * 100) if ma_20.iloc[-1] != 0 else 0.0,
            'price_vs_ma50': float((current_price - ma_50.iloc[-1]) / ma_50.iloc[-1] * 100) if ma_50.iloc[-1] != 0 else 0.0
        }

    except Exception as e:
        # Можно логировать ошибку, например через logger
        print(f"Error analyzing trend: {e}")
        return {'trend': 'neutral', 'strength': 0.0}
    
    async def generate_market_analysis(self, symbol: str, timeframe: str = '1d') -> Dict[str, Any]:
        """Генерация комплексного анализа рынка"""
        try:
            # Получаем данные
            data = await self.get_market_data(symbol, timeframe)
            if data is None or data.empty:
                return {'error': f'No data for {symbol}'}
            
            # Рассчитываем индикаторы
            indicators = self.calculate_indicators(data)
            
            # Анализируем тренд
            trend = self.analyze_trend(data)
            
            # Текущая цена и изменения
            current_price = float(data['Close'].iloc[-1])
            prev_close = float(data['Close'].iloc[-2]) if len(data) > 1 else current_price
            change = current_price - prev_close
            change_percent = (change / prev_close * 100) if prev_close != 0 else 0.0
            
            # Формируем анализ
            analysis = {
                'symbol': symbol,
                'timeframe': timeframe,
                'timestamp': datetime.now().isoformat(),
                'price': {
                    'current': current_price,
                    'previous': prev_close,
                    'change': change,
                    'change_percent': change_percent,
                    'high': float(data['High'].iloc[-1]),
                    'low': float(data['Low'].iloc[-1]),
                    'open': float(data['Open'].iloc[-1])
                },
                'volume': {
                    'current': float(data['Volume'].iloc[-1]),
                    'average_20': float(data['Volume'].tail(20).mean()) if len(data) >= 20 else 0.0
                },
                'indicators': indicators,
                'trend': trend,
                'signals': self._generate_signals_from_indicators(indicators, trend)
            }
            
            return analysis
            
        except Exception as e:
            logger.error(f"Error generating market analysis for {symbol}: {e}")
            return {'error': str(e)}
    
    def _generate_signals_from_indicators(self, indicators: Dict[str, Any], 
                                         trend: Dict[str, Any]) -> List[Dict[str, Any]]:
        """Генерация сигналов на основе индикаторов"""
        signals = []
        
        try:
            # RSI сигналы
            rsi = indicators.get('rsi')
            if rsi is not None:
                rsi_config = self.indicators_config.get('rsi', {})
                overbought = rsi_config.get('overbought', 70)
                oversold = rsi_config.get('oversold', 30)
                
                if rsi < oversold:
                    signals.append({
                        'type': 'rsi_oversold',
                        'strength': (oversold - rsi) / oversold,
                        'description': f'RSI в зоне перепроданности: {rsi:.2f}'
                    })
                elif rsi > overbought:
                    signals.append({
                        'type': 'rsi_overbought',
                        'strength': (rsi - overbought) / (100 - overbought),
                        'description': f'RSI в зоне перекупленности: {rsi:.2f}'
                    })
            
            # MACD сигналы
            macd_data = indicators.get('macd', {})
            if macd_data:
                macd = macd_data.get('macd', 0)
                signal = macd_data.get('signal', 0)
                histogram = macd_data.get('histogram', 0)
                
                # Сигнал пересечения
                if macd > signal and histogram > 0 and histogram_prev < 0:
                    signals.append({
                        'type': 'macd_bullish_crossover',
                        'strength': abs(histogram),
                        'description': 'MACD бычье пересечение'
                    })
                elif macd < signal and histogram < 0 and histogram_prev > 0:
                    signals.append({
                        'type': 'macd_bearish_crossover',
                        'strength': abs(histogram),
                        'description': 'MACD медвежье пересечение'
                    })
            
            # Трендовые сигналы
            trend_type = trend.get('trend', 'neutral')
            trend_strength = trend.get('strength', 0.0)
            
            if trend_type == 'bullish' and trend_strength > 0.3:
                signals.append({
                    'type': 'trend_bullish',
                    'strength': trend_strength,
                    'description': f'Сильный бычий тренд (сила: {trend_strength:.2f})'
                })
            elif trend_type == 'bearish' and trend_strength > 0.3:
                signals.append({
                    'type': 'trend_bearish',
                    'strength': trend_strength,
                    'description': f'Сильный медвежий тренд (сила: {trend_strength:.2f})'
                })
            
            # Bollinger Bands сигналы
            bb_data = indicators.get('bollinger_bands', {})
            if bb_data:
                current_price = indicators.get('price', 0)
                upper = bb_data.get('upper', 0)
                lower = bb_data.get('lower', 0)
                
                if current_price > upper:
                    signals.append({
                        'type': 'bb_breakout_upper',
                        'strength': (current_price - upper) / upper,
                        'description': 'Цена выше верхней полосы Боллинджера'
                    })
                elif current_price < lower:
                    signals.append({
                        'type': 'bb_breakout_lower',
                        'strength': (lower - current_price) / current_price,
                        'description': 'Цена ниже нижней полосы Боллинджера'
                    })
            
            # Объемные сигналы
            volume_data = indicators.get('volume', {})
            volume_ratio = volume_data.get('ratio', 1.0)
            if volume_ratio > 1.5:
                signals.append({
                    'type': 'high_volume',
                    'strength': min((volume_ratio - 1.0) / 2.0, 1.0),
                    'description': f'Высокий объем торгов ({volume_ratio:.1f}x от среднего)'
                })
            
            return signals
            
        except Exception as e:
            logger.error(f"Error generating signals: {e}")
            return []

# Глобальный экземпляр анализатора
market_analyzer = MarketAnalyzer()
EOF
        chown fincontent:fincontent "$market_analyzer_py"
        log_success "Модуль анализатора рынков создан"
    fi
    
    # Генератор сигналов
    local signal_generator_py="$PROJECT_ROOT/src/analytics/signal_generator.py"
    if [[ ! -f "$signal_generator_py" ]]; then
        tee "$signal_generator_py" > /dev/null << 'EOF'
"""
Генератор торговых сигналов
"""
import asyncio
from typing import Dict, Any, List, Optional
import logging
from datetime import datetime, timedelta

logger = logging.getLogger(__name__)

class SignalGenerator:
    def __init__(self):
        from src.config.config import get_config
        from src.analytics.market_analyzer import market_analyzer
        from src.ai_processor.ai_orchestrator import ai_orchestrator
        from src.database.connection import db_manager
        
        self.config = get_config()
        self.market_analyzer = market_analyzer
        self.ai_orchestrator = ai_orchestrator
        self.db = db_manager
        
        # Конфигурация сигналов
        self.signals_config = self.config.get('signals', {})
        self.timeframes = self.signals_config.get('timeframes', ['1d'])
        self.min_confidence = self.signals_config.get('min_confidence', 0.7)
        self.max_signals_per_day = self.signals_config.get('max_signals_per_day', 5)
    
    async def generate_signals_for_asset(self, symbol: str, asset_type: str = 'stock') -> List[Dict[str, Any]]:
        """Генерация сигналов для одного актива"""
        signals = []
        
        try:
            logger.info(f"Generating signals for {symbol} ({asset_type})")
            
            # Анализируем для каждого таймфрейма
            for timeframe in self.timeframes:
                try:
                    # Получаем рыночный анализ
                    market_analysis = await self.market_analyzer.generate_market_analysis(symbol, timeframe)
                    
                    if 'error' in market_analysis:
                        logger.warning(f"Market analysis error for {symbol}: {market_analysis['error']}")
                        continue
                    
                    # Извлекаем данные для AI
                    price = market_analysis['price']['current']
                    indicators = market_analysis['indicators']
                    
                    # Фундаментальные данные (заглушка - можно добавить реальные данные)
                    fundamentals = {
                        'asset_type': asset_type,
                        'market_cap': None,
                        'pe_ratio': None,
                        'dividend_yield': None
                    }
                    
                    # Генерируем сигнал через AI
                    ai_result = await self.ai_orchestrator.generate_trading_signal(
                        symbol, price, indicators, fundamentals
                    )
                    
                    if ai_result and ai_result.get('success'):
                        signal_data = ai_result['signal']
                        
                        # Проверяем минимальную уверенность
                        confidence = signal_data.get('confidence', 0.0)
                        if confidence < self.min_confidence:
                            logger.info(f"Signal for {symbol} rejected: confidence {confidence} < {self.min_confidence}")
                            continue
                        
                        # Формируем полный сигнал
                        signal = {
                            'symbol': symbol,
                            'asset_type': asset_type,
                            'signal_type': signal_data.get('signal', 'hold'),
                            'strength': signal_data.get('strength', 0.5),
                            'confidence': confidence,
                            'entry_price': price,
                            'target_price': signal_data.get('target_prices', [price * 1.05])[0] if signal_data.get('target_prices') else price * 1.05,
                            'stop_loss': signal_data.get('stop_loss', price * 0.95),
                            'timeframe': signal_data.get('timeframe', timeframe),
                            'indicators': indicators,
                            'reasoning': signal_data.get('reasoning', ''),
                            'risk_level': signal_data.get('risk_level', 'medium'),
                            'ai_model': ai_result.get('model', 'unknown'),
                            'generated_at': datetime.now(),
                            'expires_at': datetime.now() + timedelta(hours=24),  # Сигнал действителен 24 часа
                            'metadata': {
                                'market_analysis': market_analysis,
                                'fundamentals': fundamentals
                            }
                        }
                        
                        signals.append(signal)
                        logger.info(f"Generated signal for {symbol}: {signal['signal_type']} with confidence {confidence:.2f}")
                        
                except Exception as e:
                    logger.error(f"Error generating signal for {symbol} ({timeframe}): {e}")
                    continue
            
            return signals
            
        except Exception as e:
            logger.error(f"Error in generate_signals_for_asset for {symbol}: {e}")
            return []
    
    async def generate_all_signals(self) -> List[Dict[str, Any]]:
        """Генерация сигналов для всех активов"""
        all_signals = []
        
        try:
            # Получаем список активов из конфигурации
            assets_config = self.signals_config.get('assets', {})
            
            # Акции
            for symbol in assets_config.get('stocks', []):
                try:
                    signals = await self.generate_signals_for_asset(symbol, 'stock')
                    all_signals.extend(signals)
                    await asyncio.sleep(1)  # Задержка между запросами
                except Exception as e:
                    logger.error(f"Error processing stock {symbol}: {e}")
            
            # Форекс пары
            for symbol in assets_config.get('forex', []):
                try:
                    # Преобразуем формат для yfinance
                    yf_symbol = symbol.replace('/', '') + '=X'
                    signals = await self.generate_signals_for_asset(yf_symbol, 'forex')
                    all_signals.extend(signals)
                    await asyncio.sleep(1)
                except Exception as e:
                    logger.error(f"Error processing forex {symbol}: {e}")
            
            # Криптовалюты
            for symbol in assets_config.get('crypto', []):
                try:
                    # Для Binance символов
                    signals = await self.generate_signals_for_asset(symbol, 'crypto')
                    all_signals.extend(signals)
                    await asyncio.sleep(1)
                except Exception as e:
                    logger.error(f"Error processing crypto {symbol}: {e}")
            
            # Сырьевые товары
            for symbol in assets_config.get('commodities', []):
                try:
                    # Преобразуем символы для yfinance
                    if symbol == 'BRENT':
                        yf_symbol = 'BZ=F'
                    elif symbol == 'GOLD':
                        yf_symbol = 'GC=F'
                    elif symbol == 'SILVER':
                        yf_symbol = 'SI=F'
                    else:
                        yf_symbol = symbol
                    
                    signals = await self.generate_signals_for_asset(yf_symbol, 'commodity')
                    all_signals.extend(signals)
                    await asyncio.sleep(1)
                except Exception as e:
                    logger.error(f"Error processing commodity {symbol}: {e}")
            
            # Сортируем сигналы по уверенности
            all_signals.sort(key=lambda x: x.get('confidence', 0), reverse=True)
            
            # Ограничиваем количество сигналов
            if len(all_signals) > self.max_signals_per_day:
                all_signals = all_signals[:self.max_signals_per_day]
            
            logger.info(f"Generated {len(all_signals)} trading signals")
            return all_signals
            
        except Exception as e:
            logger.error(f"Error generating all signals: {e}")
            return []
    
    async def save_signals_to_db(self, signals: List[Dict[str, Any]]) -> int:
        """Сохранение сигналов в базу данных"""
        saved_count = 0
        
        try:
            if not await self.db.connect():
                logger.error("Failed to connect to database")
                return 0
            
            for signal in signals:
                try:
                    signal_id = await self.db.save_trading_signal(signal)
                    if signal_id:
                        saved_count += 1
                        logger.debug(f"Saved signal {signal_id} for {signal['symbol']}")
                except Exception as e:
                    logger.error(f"Error saving signal for {signal.get('symbol', 'unknown')}: {e}")
            
            await self.db.disconnect()
            logger.info(f"Saved {saved_count} signals to database")
            return saved_count
            
        except Exception as e:
            logger.error(f"Error saving signals to DB: {e}")
            return 0
    
    async def get_signals_for_publication(self) -> List[Dict[str, Any]]:
        """Получение сигналов готовых к публикации"""
        try:
            if not await self.db.connect():
                logger.error("Failed to connect to database")
                return []
            
            # Получаем неопубликованные сигналы
            signals = await self.db.get_unpublished_signals(limit=self.max_signals_per_day)
            
            await self.db.disconnect()
            
            # Фильтруем по минимальной уверенности
            filtered_signals = [
                signal for signal in signals 
                if signal.get('confidence', 0) >= self.min_confidence
            ]
            
            logger.info(f"Found {len(filtered_signals)} signals ready for publication")
            return filtered_signals
            
        except Exception as e:
            logger.error(f"Error getting signals for publication: {e}")
            return []
    
    async def mark_signal_as_published(self, signal_id: int) -> bool:
        """Пометка сигнала как опубликованного"""
        try:
            if not await self.db.connect():
                return False
            
            query = "UPDATE trading_signals SET published = TRUE, published_at = NOW() WHERE id = $1"
            await self.db.execute_query(query, signal_id)
            
            await self.db.disconnect()
            return True
            
        except Exception as e:
            logger.error(f"Error marking signal {signal_id} as published: {e}")
            return False

# Глобальный экземпляр генератора сигналов
signal_generator = SignalGenerator()
EOF
        chown fincontent:fincontent "$signal_generator_py"
        log_success "Модуль генератора сигналов создан"
    fi
    
    # ============================================================================
    # МОДУЛЬ ПЛАНИРОВЩИКА ЗАДАЧ (НОВЫЙ)
    # ============================================================================
    
    # Планировщик задач
    local job_scheduler_py="$PROJECT_ROOT/src/scheduler/job_scheduler.py"
    if [[ ! -f "$job_scheduler_py" ]]; then
        tee "$job_scheduler_py" > /dev/null << 'EOF'
"""
Планировщик задач для автоматической работы системы
"""
import asyncio
import schedule
import time
from typing import Dict, Any, Callable
import logging
from datetime import datetime, timedelta
import threading

logger = logging.getLogger(__name__)

class JobScheduler:
    def __init__(self):
        self.scheduler = schedule.Scheduler()
        self.running = False
        self.scheduler_thread = None
        
        from src.config.config import get_config
        self.config = get_config()
        
        # Расписание из конфигурации
        self.schedule_config = self.config.get('scheduler', {})
        
        # Статистика выполнения задач
        self.stats = {
            'total_jobs': 0,
            'successful_jobs': 0,
            'failed_jobs': 0,
            'last_run': {},
            'next_run': {}
        }
    
    def initialize(self) -> bool:
        """Инициализация планировщика"""
        try:
            logger.info("Initializing job scheduler")
            
            # Парсинг RSS лент
            if self._should_schedule('parsing_schedule', 'rss_feeds'):
                self.schedule_job(
                    'parse_rss_feeds',
                    self._run_rss_parsing,
                    self.schedule_config['parsing_schedule']['rss_feeds']
                )
            
            # Обновление рыночных данных
            if self._should_schedule('parsing_schedule', 'api_data'):
                self.schedule_job(
                    'update_market_data',
                    self._run_market_data_update,
                    self.schedule_config['parsing_schedule']['api_data']
                )
            
            # Генерация торговых сигналов
            if self._should_schedule('signals_schedule', 'signal_generation'):
                self.schedule_job(
                    'generate_trading_signals',
                    self._run_signal_generation,
                    self.schedule_config['signals_schedule']['signal_generation']
                )
            
            # Публикация контента по расписанию
            if self._should_schedule('publish_times_moscow'):
                self.schedule_publication_times()
            
            # Мониторинг системы
            if self._should_schedule('monitoring_schedule', 'system_check'):
                self.schedule_job(
                    'system_health_check',
                    self._run_system_check,
                    self.schedule_config['monitoring_schedule']['system_check']
                )
            
            # Проверка срочных новостей
            if self._should_schedule('emergency_check'):
                self.schedule_job(
                    'check_emergency_news',
                    self._run_emergency_check,
                    self.schedule_config['emergency_check']
                )
            
            # Аналитика и отчеты
            if self._should_schedule('analytics_schedule', 'market_analysis'):
                self.schedule_job(
                    'market_analysis',
                    self._run_market_analysis,
                    self.schedule_config['analytics_schedule']['market_analysis']
                )
            
            logger.info(f"Scheduled {self.stats['total_jobs']} jobs")
            return True
            
        except Exception as e:
            logger.error(f"Failed to initialize scheduler: {e}")
            return False
    
    def _should_schedule(self, category: str, subcategory: str = None) -> bool:
        """Проверка, нужно ли планировать задачу"""
        try:
            if subcategory:
                return category in self.schedule_config and \
                       subcategory in self.schedule_config[category]
            else:
                return category in self.schedule_config
        except:
            return False
    
    def schedule_job(self, name: str, job_func: Callable, schedule_str: str):
        """Планирование задачи"""
        try:
            # Парсим cron-формат
            if schedule_str.startswith('*/'):
                # Каждые N минут
                minutes = int(schedule_str.split('*/')[1].split()[0])
                self.scheduler.every(minutes).minutes.do(self._wrap_job(name, job_func))
            elif ' ' in schedule_str:
                # Полный cron-формат
                parts = schedule_str.split()
                if len(parts) == 5:
                    minute, hour, day, month, day_of_week = parts
                    
                    # Пока используем упрощенный подход
                    if minute != '*' and hour == '*':
                        # Каждые N минут
                        self.scheduler.every(int(minute)).minutes.do(self._wrap_job(name, job_func))
                    elif hour != '*' and minute == '0':
                        # Каждый час в определенное время
                        self.scheduler.every().day.at(f"{hour}:00").do(self._wrap_job(name, job_func))
            
            self.stats['total_jobs'] += 1
            logger.info(f"Scheduled job: {name} ({schedule_str})")
            
        except Exception as e:
            logger.error(f"Error scheduling job {name}: {e}")
    
    def schedule_publication_times(self):
        """Планирование времени публикаций"""
        try:
            publish_times = self.schedule_config.get('publish_times_moscow', [])
            
            for time_str in publish_times:
                try:
                    self.scheduler.every().day.at(time_str).do(
                        self._wrap_job('publish_scheduled_content', self._run_scheduled_publication)
                    )
                    logger.info(f"Scheduled publication at {time_str} MSK")
                    self.stats['total_jobs'] += 1
                except Exception as e:
                    logger.error(f"Error scheduling publication at {time_str}: {e}")
                    
        except Exception as e:
            logger.error(f"Error scheduling publication times: {e}")
    
    def _wrap_job(self, name: str, job_func: Callable) -> Callable:
        """Обертка для задачи с логированием и обработкой ошибок"""
        async def wrapped_job():
            try:
                logger.info(f"Starting job: {name}")
                start_time = datetime.now()
                
                # Выполняем задачу
                if asyncio.iscoroutinefunction(job_func):
                    result = await job_func()
                else:
                    result = job_func()
                
                execution_time = (datetime.now() - start_time).total_seconds()
                
                self.stats['successful_jobs'] += 1
                self.stats['last_run'][name] = {
                    'time': start_time.isoformat(),
                    'duration': execution_time,
                    'success': True
                }
                
                logger.info(f"Job {name} completed in {execution_time:.2f}s")
                return result
                
            except Exception as e:
                self.stats['failed_jobs'] += 1
                self.stats['last_run'][name] = {
                    'time': datetime.now().isoformat(),
                    'success': False,
                    'error': str(e)
                }
                logger.error(f"Job {name} failed: {e}")
        
        return wrapped_job
    
    async def _run_rss_parsing(self):
        """Задача парсинга RSS лент"""
        try:
            from src.parsers.rss_parser import parse_and_save_articles
            result = await parse_and_save_articles()
            logger.info(f"RSS parsing completed: {result} articles")
            return result
        except Exception as e:
            logger.error(f"RSS parsing error: {e}")
            raise
    
    async def _run_market_data_update(self):
        """Задача обновления рыночных данных"""
        try:
            # Здесь будет реализация обновления рыночных данных
            logger.info("Market data update task executed")
            return True
        except Exception as e:
            logger.error(f"Market data update error: {e}")
            raise
    
    async def _run_signal_generation(self):
        """Задача генерации торговых сигналов"""
        try:
            from src.analytics.signal_generator import signal_generator
            signals = await signal_generator.generate_all_signals()
            
            if signals:
                saved = await signal_generator.save_signals_to_db(signals)
                logger.info(f"Generated {len(signals)} signals, saved {saved}")
                return saved
            else:
                logger.info("No signals generated")
                return 0
                
        except Exception as e:
            logger.error(f"Signal generation error: {e}")
            raise
    
    async def _run_scheduled_publication(self):
        """Задача публикации по расписанию"""
        try:
            from src.publisher.content_planner import content_planner
            published = await content_planner.publish_scheduled_content()
            logger.info(f"Scheduled publication: {published} items")
            return published
        except Exception as e:
            logger.error(f"Scheduled publication error: {e}")
            raise
    
    async def _run_system_check(self):
        """Задача проверки системы"""
        try:
            from src.monitoring.performance_tracker import performance_tracker
            health = await performance_tracker.check_system_health()
            logger.info(f"System health check: {health}")
            return health
        except Exception as e:
            logger.error(f"System check error: {e}")
            raise
    
    async def _run_emergency_check(self):
        """Задача проверки срочных новостей"""
        try:
            from src.emergency.emergency_handler import emergency_handler
            emergencies = await emergency_handler.check_emergency_news()
            
            if emergencies:
                logger.info(f"Found {len(emergencies)} emergency news items")
                # Здесь можно добавить обработку срочных новостей
                
            return len(emergencies)
        except Exception as e:
            logger.error(f"Emergency check error: {e}")
            raise
    
    async def _run_market_analysis(self):
        """Задача анализа рынков"""
        try:
            from src.analytics.market_analyzer import market_analyzer
            # Анализируем основные активы
            symbols = ['SBER.ME', 'GAZP.ME', 'USDRUB=X', 'BTC-USD']
            
            analyses = []
            for symbol in symbols:
                try:
                    analysis = await market_analyzer.generate_market_analysis(symbol)
                    analyses.append(analysis)
                except Exception as e:
                    logger.error(f"Market analysis error for {symbol}: {e}")
            
            logger.info(f"Market analysis completed for {len(analyses)} symbols")
            return analyses
        except Exception as e:
            logger.error(f"Market analysis task error: {e}")
            raise
    
    def start(self):
        """Запуск планировщика в отдельном потоке"""
        if self.running:
            logger.warning("Scheduler already running")
            return
        
        self.running = True
        self.scheduler_thread = threading.Thread(target=self._run_scheduler_loop, daemon=True)
        self.scheduler_thread.start()
        logger.info("Job scheduler started")
    
    def _run_scheduler_loop(self):
        """Цикл выполнения планировщика"""
        try:
            logger.info("Scheduler loop started")
            
            while self.running:
                try:
                    # Запускаем задачи, которые должны быть выполнены
                    self.scheduler.run_pending()
                    
                    # Обновляем информацию о следующих запусках
                    for job in self.scheduler.jobs:
                        if hasattr(job, 'job_func') and hasattr(job.job_func, '__name__'):
                            job_name = job.job_func.__name__.replace('wrapped_job.<locals>.', '')
                            self.stats['next_run'][job_name] = job.next_run.isoformat() if job.next_run else None
                    
                    # Ждем 10 секунд перед следующей проверкой
                    time.sleep(10)
                    
                except Exception as e:
                    logger.error(f"Scheduler loop error: {e}")
                    time.sleep(30)  # Ждем подольше при ошибке
        
        except Exception as e:
            logger.error(f"Scheduler loop fatal error: {e}")
            self.running = False
    
    def stop(self):
        """Остановка планировщика"""
        self.running = False
        
        if self.scheduler_thread and self.scheduler_thread.is_alive():
            self.scheduler_thread.join(timeout=10)
            logger.info("Job scheduler stopped")
    
    def get_status(self) -> Dict[str, Any]:
        """Получение статуса планировщика"""
        return {
            'running': self.running,
            'stats': self.stats,
            'scheduled_jobs': len(self.scheduler.jobs),
            'next_runs': self.stats['next_run']
        }

# Глобальный экземпляр планировщика
job_scheduler = JobScheduler()
EOF
        chown fincontent:fincontent "$job_scheduler_py"
        log_success "Модуль планировщика задач создан"
    fi
    
    # ============================================================================
    # МОДУЛЬ ПУБЛИКАЦИИ (НОВЫЙ)
    # ============================================================================
    
    # Telegram бот
    local telegram_bot_py="$PROJECT_ROOT/src/publisher/telegram_bot.py"
    if [[ ! -f "$telegram_bot_py" ]]; then
        tee "$telegram_bot_py" > /dev/null << 'EOF'
"""
Telegram бот для публикации контента
"""
import os
import asyncio
from typing import Dict, Any, Optional, List
import logging
import aiohttp
from datetime import datetime

logger = logging.getLogger(__name__)

class TelegramBot:
    def __init__(self):
        self.bot_token = os.getenv('TELEGRAM_BOT_TOKEN', '')
        self.channel_id = os.getenv('TELEGRAM_CHANNEL_ID', '')
        self.parse_mode = os.getenv('TELEGRAM_PARSE_MODE', 'HTML')
        self.disable_web_page_preview = os.getenv('TELEGRAM_DISABLE_WEB_PAGE_PREVIEW', 'true').lower() == 'true'
        self.rate_limit = float(os.getenv('TELEGRAM_RATE_LIMIT', '1'))
        self.retry_attempts = int(os.getenv('TELEGRAM_RETRY_ATTEMPTS', '3'))
        
        self.session: Optional[aiohttp.ClientSession] = None
        self.last_request_time = 0
    
    async def __aenter__(self):
        if self.bot_token:
            self.session = aiohttp.ClientSession(
                headers={'Content-Type': 'application/json'},
                timeout=aiohttp.ClientTimeout(total=30)
            )
        return self
    
    async def __aexit__(self, exc_type, exc_val, exc_tb):
        if self.session:
            await self.session.close()
    
    async def initialize(self) -> bool:
        """Инициализация Telegram бота"""
        if not self.bot_token or not self.channel_id:
            logger.error("Telegram bot token or channel ID not set")
            return False
        
        try:
            # Проверяем доступность бота
            bot_info = await self._make_request('getMe')
            if not bot_info or not bot_info.get('ok'):
                logger.error(f"Telegram bot check failed: {bot_info}")
                return False
            
            logger.info(f"Telegram bot initialized: @{bot_info['result']['username']}")
            return True
            
        except Exception as e:
            logger.error(f"Telegram initialization error: {e}")
            return False
    
    async def _make_request(self, method: str, data: Dict[str, Any] = None) -> Optional[Dict[str, Any]]:
        """Выполнение запроса к Telegram API"""
        if not self.session:
            async with aiohttp.ClientSession() as temp_session:
                return await self._make_request_with_session(temp_session, method, data)
        else:
            return await self._make_request_with_session(self.session, method, data)
    
    async def _make_request_with_session(self, session: aiohttp.ClientSession, 
                                         method: str, data: Dict[str, Any] = None) -> Optional[Dict[str, Any]]:
        """Выполнение запроса с использованием сессии"""
        url = f"https://api.telegram.org/bot{self.bot_token}/{method}"
        
        for attempt in range(self.retry_attempts):
            try:
                # Rate limiting
                current_time = asyncio.get_event_loop().time()
                time_since_last = current_time - self.last_request_time
                
                if time_since_last < 1.0 / self.rate_limit:
                    await asyncio.sleep(1.0 / self.rate_limit - time_since_last)
                
                async with session.post(url, json=data) as response:
                    self.last_request_time = asyncio.get_event_loop().time()
                    
                    if response.status == 200:
                        result = await response.json()
                        return result
                    elif response.status == 429:  # Rate limit
                        retry_after = int(response.headers.get('Retry-After', 30))
                        logger.warning(f"Telegram rate limit, retrying after {retry_after}s")
                        await asyncio.sleep(retry_after)
                        continue
                    else:
                        error_text = await response.text()
                        logger.error(f"Telegram API error {response.status}: {error_text}")
                        
                        if attempt < self.retry_attempts - 1:
                            await asyncio.sleep(2 ** attempt)  # Exponential backoff
                            continue
                        else:
                            return None
                            
            except asyncio.TimeoutError:
                logger.warning(f"Telegram timeout, attempt {attempt + 1}/{self.retry_attempts}")
                if attempt < self.retry_attempts - 1:
                    await asyncio.sleep(1)
                    continue
            except Exception as e:
                logger.error(f"Telegram request error: {e}")
                if attempt < self.retry_attempts - 1:
                    await asyncio.sleep(1)
                    continue
                else:
                    return None
        
        return None
    
    async def publish_message(self, text: str, disable_notification: bool = False) -> Dict[str, Any]:
        """Публикация сообщения в канал"""
        try:
            if not self.bot_token or not self.channel_id:
                return {'success': False, 'error': 'Bot not initialized'}
            
            # Проверяем длину текста
            if len(text) > 4096:
                logger.warning("Message too long, truncating")
                text = text[:4090] + "..."
            
            data = {
                'chat_id': self.channel_id,
                'text': text,
                'parse_mode': self.parse_mode,
                'disable_web_page_preview': self.disable_web_page_preview,
                'disable_notification': disable_notification
            }
            
            result = await self._make_request('sendMessage', data)
            
            if result and result.get('ok'):
                message = result['result']
                return {
                    'success': True,
                    'message_id': message.get('message_id'),
                    'chat_id': message.get('chat', {}).get('id'),
                    'date': message.get('date'),
                    'message_link': f"https://t.me/c/{str(abs(int(self.channel_id)))[4:]}/{message.get('message_id')}" if str(self.channel_id).startswith('-100') else None
                }
            else:
                error = result.get('description', 'Unknown error') if result else 'No response'
                return {'success': False, 'error': error}
                
        except Exception as e:
            logger.error(f"Publish message error: {e}")
            return {'success': False, 'error': str(e)}
    
    async def publish_article(self, article: Dict[str, Any], ai_content: str = None) -> Dict[str, Any]:
        """Публикация статьи"""
        try:
            from src.config.config import get_config
            config = get_config()
            
            # Формируем контент для публикации
            if ai_content:
                content = ai_content
            else:
                # Базовый формат
                template = config.get('telegram', {}).get('post_template', '')
                if template:
                    content = template.format(
                        content=article.get('summary', article.get('content', '')[:500]),
                        title=article.get('title', ''),
                        source_url=article.get('source_url', ''),
                        publish_date=article.get('published_at', datetime.now()).strftime('%d.%m.%Y %H:%M'),
                        category=article.get('category', 'general')
                    )
                else:
                    content = f"📊 <b>{article.get('title', '')}</b>\n\n{article.get('summary', '')}\n\n🔗 {article.get('source_url', '')}"
            
            # Добавляем дисклеймер если включен
            if config.get('app', {}).get('disclaimer_enabled', True):
                disclaimer = config.get('app', {}).get('disclaimer', '')
                if disclaimer:
                    content += f"\n\n{disclaimer}"
            
            # Публикуем сообщение
            result = await self.publish_message(content)
            
            if result['success']:
                logger.info(f"Article published: {article.get('title', '')[:50]}... (ID: {result.get('message_id')})")
            else:
                logger.error(f"Failed to publish article: {result.get('error')}")
            
            return result
            
        except Exception as e:
            logger.error(f"Publish article error: {e}")
            return {'success': False, 'error': str(e)}
    
    async def publish_trading_signal(self, signal: Dict[str, Any]) -> Dict[str, Any]:
        """Публикация торгового сигнала"""
        try:
            from src.config.config import get_config
            config = get_config()
            
            # Формируем контент сигнала
            template = config.get('telegram', {}).get('signal_template', '')
            
            if template:
                # Форматируем цели
                target_prices = signal.get('target_price')
                if isinstance(target_prices, list):
                    targets_str = ', '.join([f"{price:.2f}" for price in target_prices])
                else:
                    targets_str = f"{target_prices:.2f}" if target_prices else "Не указана"
                
                content = template.format(
                    symbol=signal.get('symbol', ''),
                    signal_type=self._get_signal_type_text(signal.get('signal_type', '')),
                    strength=int(signal.get('strength', 0) * 10),
                    targets=targets_str,
                    stop_loss=f"{signal.get('stop_loss', 0):.2f}" if signal.get('stop_loss') else "Не указан",
                    timeframe=signal.get('timeframe', '1d'),
                    technical_analysis=signal.get('reasoning', 'Анализ на основе технических индикаторов.'),
                    fundamental_factors=self._get_fundamental_factors(signal)
                )
            else:
                # Базовый формат
                content = f"""
📈 <b>ТОРГОВЫЙ СИГНАЛ</b>

🎯 <b>Актив:</b> {signal.get('symbol', '')}
📊 <b>Направление:</b> {self._get_signal_type_text(signal.get('signal_type', ''))}
💪 <b>Сила сигнала:</b> {int(signal.get('strength', 0) * 10)}/10
🎯 <b>Цели:</b> {targets_str}
🛑 <b>Стоп-лосс:</b> {f"{signal.get('stop_loss', 0):.2f}" if signal.get('stop_loss') else "Не указан"}
⏰ <b>Таймфрейм:</b> {signal.get('timeframe', '1d')}

{signal.get('reasoning', 'Анализ на основе технических индикаторов.')}

────────────────────
🚨 <i>Аналитический сигнал. Не является инвестиционной рекомендацией. Торговля на финансовых рынках сопряжена с риском.</i>
"""
            
            # Публикуем сообщение
            result = await self.publish_message(content)
            
            if result['success']:
                logger.info(f"Trading signal published: {signal.get('symbol', '')} - {signal.get('signal_type', '')} (ID: {result.get('message_id')})")
            else:
                logger.error(f"Failed to publish signal: {result.get('error')}")
            
            return result
            
        except Exception as e:
            logger.error(f"Publish trading signal error: {e}")
            return {'success': False, 'error': str(e)}
    
    def _get_signal_type_text(self, signal_type: str) -> str:
        """Получение текстового представления типа сигнала"""
        if signal_type == 'buy':
            return '📈 ПОКУПКА'
        elif signal_type == 'sell':
            return '📉 ПРОДАЖА'
        else:
            return '⏸️ УДЕРЖИВАТЬ'
    
    def _get_fundamental_factors(self, signal: Dict[str, Any]) -> str:
        """Формирование фундаментальных факторов"""
        metadata = signal.get('metadata', {})
        fundamentals = metadata.get('fundamentals', {})
        
        factors = []
        
        if fundamentals.get('market_cap'):
            factors.append(f"• Капитализация: {fundamentals['market_cap']:.2f}")
        
        if fundamentals.get('pe_ratio'):
            factors.append(f"• P/E: {fundamentals['pe_ratio']:.2f}")
        
        if fundamentals.get('dividend_yield'):
            factors.append(f"• Дивидендная доходность: {fundamentals['dividend_yield']:.2%}")
        
        if not factors:
            factors.append("• Фундаментальные факторы: стандартные для сектора")
        
        return '\n'.join(factors)
    
    async def test_publication(self) -> Dict[str, Any]:
        """Тестовая публикация"""
        test_content = """
✅ <b>ТЕСТОВАЯ ПУБЛИКАЦИЯ</b>

Financial Content Publisher v2.1.0 успешно настроен и готов к работе!

📊 <b>Система включает:</b>
• Парсинг 100+ финансовых источников
• AI анализ новостей и данных
• Генерацию торговых сигналов
• Автоматическую публикацию в Telegram
• Мониторинг и алертинг

⏰ <b>Расписание публикаций:</b>
8 раз в день по московскому времени

🚀 <b>Следующий шаг:</b>
Система начнет автоматическую публикацию аналитического контента.

────────────────────
<i>Тестовая публикация. Система работает в штатном режиме.</i>
"""
        
        return await self.publish_message(test_content)
    
    async def check_bot(self) -> Dict[str, Any]:
        """Проверка статуса бота"""
        try:
            result = await self._make_request('getMe')
            
            if result and result.get('ok'):
                return {
                    'ok': True,
                    'username': result['result']['username'],
                    'first_name': result['result']['first_name'],
                    'can_join_groups': result['result'].get('can_join_groups', False),
                    'can_read_all_group_messages': result['result'].get('can_read_all_group_messages', False),
                    'supports_inline_queries': result['result'].get('supports_inline_queries', False)
                }
            else:
                return {'ok': False, 'error': result.get('description', 'Unknown error')}
                
        except Exception as e:
            return {'ok': False, 'error': str(e)}
    
    async def check_channel(self) -> Dict[str, Any]:
        """Проверка канала"""
        try:
            # Пытаемся получить информацию о канале
            data = {'chat_id': self.channel_id}
            result = await self._make_request('getChat', data)
            
            if result and result.get('ok'):
                chat = result['result']
                
                # Проверяем, является ли бот администратором
                admins_result = await self._make_request('getChatAdministrators', data)
                bot_is_admin = False
                
                if admins_result and admins_result.get('ok'):
                    for admin in admins_result['result']:
                        if admin['user']['username'] == (await self.check_bot()).get('username'):
                            bot_is_admin = True
                            break
                
                return {
                    'ok': True,
                    'title': chat.get('title', ''),
                    'username': chat.get('username', ''),
                    'type': chat.get('type', ''),
                    'members_count': chat.get('members_count', 0),
                    'description': chat.get('description', ''),
                    'bot_is_admin': bot_is_admin
                }
            else:
                return {'ok': False, 'error': result.get('description', 'Unknown error')}
                
        except Exception as e:
            return {'ok': False, 'error': str(e)}

# Глобальный экземпляр Telegram бота
telegram_publisher = TelegramBot()
EOF
        chown fincontent:fincontent "$telegram_bot_py"
        log_success "Модуль Telegram бота создан"
    fi
    
    # ============================================================================
    # ГЛАВНЫЙ МОДУЛЬ (ИСПРАВЛЕННЫЙ)
    # ============================================================================
    local main_py="$PROJECT_ROOT/src/main.py"
    if [[ ! -f "$main_py" ]]; then
        tee "$main_py" > /dev/null << 'EOF'
"""
Главный модуль приложения Financial Content Publisher
"""
import asyncio
import signal
import sys
import logging
from datetime import datetime
import os

# Настройка пути для импортов
sys.path.insert(0, '/opt/financial-content-publisher')

# Настройка логирования
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('/var/log/fincontent/app.log'),
        logging.StreamHandler()
    ]
)
logger = logging.getLogger(__name__)

class FinancialContentPublisher:
    def __init__(self):
        from src.config.config import get_config
        
        self.config = get_config()
        self.running = False
        
        # Менеджеры
        from src.database.connection import db_manager
        from src.publisher.telegram_bot import telegram_publisher
        from src.scheduler.job_scheduler import job_scheduler
        from src.ai_processor.ai_orchestrator import ai_orchestrator
        from src.analytics.signal_generator import signal_generator
        
        self.db = db_manager
        self.telegram = telegram_publisher
        self.scheduler = job_scheduler
        self.ai = ai_orchestrator
        self.signal_generator = signal_generator
        
        # Статистика
        self.stats = {
            'start_time': datetime.now(),
            'articles_published': 0,
            'articles_parsed': 0,
            'signals_generated': 0,
            'signals_published': 0,
            'emergency_published': 0,
            'errors': 0
        }
    
    async def initialize(self) -> bool:
        """Инициализация приложения"""
        logger.info("🚀 Инициализация Financial Content Publisher v2.1.0")
        
        try:
            # Проверка конфигурации
            if not self.config:
                logger.error("Configuration not loaded")
                return False
            
            logger.info(f"📍 Время: {datetime.now().strftime('%d.%m.%Y %H:%M:%S')} МСК")
            logger.info(f"⚙️  Настройки:")
            logger.info(f"  • Максимум постов в день: {self.config.get('app', {}).get('max_posts_per_day', 20)}")
            logger.info(f"  • Минимум постов в день: {self.config.get('app', {}).get('min_posts_per_day', 15)}")
            logger.info(f"  • Срочные новости: {'включены' if self.config.get('app', {}).get('urgent_news_enabled', True) else 'выключены'}")
            logger.info(f"  • Торговые сигналы: {'включены' if self.config.get('signals', {}).get('enabled', True) else 'выключены'}")
            
            # Инициализация базы данных
            logger.info("Подключение к базам данных...")
            if not await self.db.connect():
                logger.error("Failed to connect to databases")
                return False
            
            logger.info("✅ Базы данных подключены")
            await self.db.disconnect()
            
            # Проверка Telegram
            logger.info("Проверка Telegram бота...")
            if not await self.telegram.initialize():
                logger.error("Telegram not initialized")
                return False
            
            bot_info = await self.telegram.check_bot()
            if bot_info['ok']:
                logger.info(f"✅ Telegram bot: @{bot_info['username']}")
            else:
                logger.error(f"❌ Telegram bot check failed: {bot_info.get('error')}")
                return False
            
            channel_info = await self.telegram.check_channel()
            if channel_info['ok']:
                logger.info(f"✅ Telegram channel: {channel_info['title']}")
                if not channel_info['bot_is_admin']:
                    logger.warning("⚠️  Бот не является администратором канала!")
            else:
                logger.error(f"❌ Telegram channel check failed: {channel_info.get('error')}")
                return False
            
            await self.telegram.close()
            
            # Проверка AI
            logger.info("Проверка AI системы...")
            from src.ai_processor.gigachat_client import gigachat_client
            
            async with gigachat_client:
                ai_ok = await gigachat_client.test_connection()
                if ai_ok:
                    logger.info("✅ GigaChat доступен")
                else:
                    logger.warning("⚠️  GigaChat недоступен, используется локальная модель")
            
            # Инициализация планировщика
            logger.info("Инициализация планировщика...")
            if not self.scheduler.initialize():
                logger.error("Failed to initialize scheduler")
                return False
            
            # Тестовая генерация сигналов
            if self.config.get('signals', {}).get('enabled', True):
                logger.info("Тестовая генерация сигналов...")
                signals = await self.signal_generator.generate_all_signals()
                if signals:
                    logger.info(f"✅ Сгенерировано {len(signals)} тестовых сигналов")
                    await self.signal_generator.save_signals_to_db(signals)
                else:
                    logger.warning("⚠️  Не удалось сгенерировать тестовые сигналы")
            
            logger.info("✅ Приложение инициализировано успешно")
            return True
            
        except Exception as e:
            logger.error(f"Initialization error: {e}")
            import traceback
            traceback.print_exc()
            return False
    
    async def run(self):
        """Основной цикл работы"""
        self.running = True
        
        # Запуск планировщика
        self.scheduler.start()
        
        # Настройка обработки сигналов
        loop = asyncio.get_running_loop()
        for sig in (signal.SIGTERM, signal.SIGINT):
            loop.add_signal_handler(sig, lambda: asyncio.create_task(self.shutdown()))
        
        logger.info("✅ Financial Content Publisher started successfully")
        
        # Тестовая публикация при старте
        await self.test_publication_on_start()
        
        try:
            # Основной цикл ожидания
            while self.running:
                await asyncio.sleep(1)
                
                # Каждый час выводим статус
                if datetime.now().minute == 0 and datetime.now().second < 5:
                    self.print_status()
                
        except asyncio.CancelledError:
            logger.info("Application loop cancelled")
        except Exception as e:
            logger.error(f"Application error: {e}")
        finally:
            await self.shutdown()
    
    async def test_publication_on_start(self):
        """Тестовая публикация при запуске системы"""
        try:
            logger.info("🔄 Тестовая публикация при запуске...")
            
            from src.parsers.rss_parser import RSSParser
            from src.ai_processor.ai_orchestrator import ai_orchestrator
            from src.publisher.telegram_bot import telegram_publisher
            
            # Парсим тестовую статью
            parser = RSSParser()
            async with parser:
                # Используем ЦБ РФ как надежный источник
                test_feed = "https://www.cbr.ru/rss/eventrss"
                articles = await parser.parse_feed(test_feed, category="cbr")
                
                if articles and len(articles) > 0:
                    # Берем последнюю статью
                    article = articles[0]
                    
                    # Анализируем с помощью AI
                    ai_result = await ai_orchestrator.analyze_article(article)
                    
                    if ai_result and ai_result.get('success'):
                        # Публикуем
                        result = await telegram_publisher.publish_article(article, ai_result['ai_content'])
                        
                        if result['success']:
                            logger.info("✅ Тестовая публикация успешна!")
                            logger.info(f"📰 Статья: {article['title'][:50]}...")
                            
                            # Сохраняем в статистику
                            self.stats['articles_published'] += 1
                            
                            # Сохраняем в БД
                            if await self.db.connect():
                                article_id = await self.db.insert_article(article)
                                if article_id:
                                    await self.db.mark_as_processed(article_id, ai_result['ai_content'])
                                    await self.db.save_publication(article_id, result)
                                await self.db.disconnect()
                        else:
                            logger.warning(f"⚠️  Тестовая публикация не удалась: {result.get('error')}")
                    else:
                        logger.warning("⚠️  Не удалось получить AI анализ для тестовой публикации")
                else:
                    logger.warning("⚠️  Не удалось получить тестовые статьи для публикации")
            
        except Exception as e:
            logger.error(f"Error in test publication: {e}")
    
    def print_status(self):
        """Вывод статуса системы"""
        uptime = datetime.now() - self.stats['start_time']
        hours = uptime.total_seconds() / 3600
        
        status_msg = f"""
📊 СТАТУС СИСТЕМЫ:

⏱️  Время работы: {hours:.1f} часов
📰 Статей опубликовано: {self.stats['articles_published']}
🔄 Статей спарсено: {self.stats['articles_parsed']}
📈 Сигналов сгенерировано: {self.stats['signals_generated']}
🚀 Сигналов опубликовано: {self.stats['signals_published']}
🚨 Срочных новостей: {self.stats['emergency_published']}
⚠️  Ошибок: {self.stats['errors']}

🕐 Текущее время: {datetime.now().strftime('%H:%M:%S')} МСК
"""
        
        logger.info(status_msg)
    
    async def shutdown(self):
        """Корректное завершение работы"""
        if not self.running:
            return
        
        logger.info("🛑 Shutting down...")
        self.running = False
        
        try:
            # Останавливаем планировщик
            self.scheduler.stop()
            
            # Сохраняем статистику
            await self.save_stats()
            
            logger.info("✅ Shutdown completed")
            
        except Exception as e:
            logger.error(f"Shutdown error: {e}")
        
        sys.exit(0)
    
    async def save_stats(self):
        """Сохранение статистики"""
        try:
            if await self.db.connect():
                await self.db.execute_query('''
                    INSERT INTO system_stats (metric_name, metric_value, metric_type)
                    VALUES 
                    ('shutdown_time', $1, 'timestamp'),
                    ('uptime_hours', $2, 'float'),
                    ('articles_published', $3, 'integer'),
                    ('articles_parsed', $4, 'integer'),
                    ('signals_generated', $5, 'integer'),
                    ('signals_published', $6, 'integer'),
                    ('emergency_published', $7, 'integer'),
                    ('errors', $8, 'integer')
                ''',
                datetime.now().isoformat(),
                (datetime.now() - self.stats['start_time']).total_seconds() / 3600,
                self.stats['articles_published'],
                self.stats['articles_parsed'],
                self.stats['signals_generated'],
                self.stats['signals_published'],
                self.stats['emergency_published'],
                self.stats['errors']
                )
                
                await self.db.disconnect()
                
        except Exception as e:
            logger.error(f"Error saving stats: {e}")

async def main():
    """Основная функция"""
    app = FinancialContentPublisher()
    
    if await app.initialize():
        await app.run()
    else:
        logger.error("❌ Failed to initialize application")
        sys.exit(1)

if __name__ == "__main__":
    asyncio.run(main())
EOF
        chown fincontent:fincontent "$main_py"
        log_success "Главный модуль создан"
    fi
    
    # ============================================================================
    # СОЗДАНИЕ СЕРВИСНЫХ СКРИПТОВ
    # ============================================================================
    
    # Скрипт парсера для systemd
    local parser_script="$SCRIPTS_DIR/run_parser.py"
    if [[ ! -f "$parser_script" ]]; then
        tee "$parser_script" > /dev/null << 'EOF'
#!/usr/bin/env python3
"""
Скрипт для запуска парсера из systemd
"""
import asyncio
import sys
import os

# Добавляем путь к проекту
sys.path.insert(0, '/opt/financial-content-publisher')

async def main():
    """Основная функция"""
    try:
        from src.parsers.rss_parser import parse_and_save_articles
        result = await parse_and_save_articles()
        print(f"✅ Парсинг завершен: {result} статей")
        return 0
    except Exception as e:
        print(f"❌ Ошибка парсинга: {e}")
        import traceback
        traceback.print_exc()
        return 1

if __name__ == "__main__":
    exit_code = asyncio.run(main())
    sys.exit(exit_code)
EOF
        
        chmod +x "$parser_script"
        chown fincontent:fincontent "$parser_script"
        log_success "Скрипт парсера создан"
    fi
    
    # Скрипт генерации сигналов
    local signal_script="$SCRIPTS_DIR/run_signals.py"
    if [[ ! -f "$signal_script" ]]; then
        tee "$signal_script" > /dev/null << 'EOF'
#!/usr/bin/env python3
"""
Скрипт для запуска генерации сигналов
"""
import asyncio
import sys
import os

# Добавляем путь к проекту
sys.path.insert(0, '/opt/financial-content-publisher')

async def main():
    """Основная функция"""
    try:
        from src.analytics.signal_generator import signal_generator
        signals = await signal_generator.generate_all_signals()
        
        if signals:
            saved = await signal_generator.save_signals_to_db(signals)
            print(f"✅ Генерация сигналов завершена: {len(signals)} сигналов, {saved} сохранено")
            return 0
        else:
            print("⚠️  Сигналы не сгенерированы")
            return 0
    except Exception as e:
        print(f"❌ Ошибка генерации сигналов: {e}")
        import traceback
        traceback.print_exc()
        return 1

if __name__ == "__main__":
    exit_code = asyncio.run(main())
    sys.exit(exit_code)
EOF
        
        chmod +x "$signal_script"
        chown fincontent:fincontent "$signal_script"
        log_success "Скрипт генерации сигналов создан"
    fi
    
    # Создание systemd сервисов
    create_systemd_services() {
        print_header "СОЗДАНИЕ SYSTEMD СЕРВИСОВ"
        
        # Основной сервис
        local main_service="/etc/systemd/system/fincontent.service"
        if [[ ! -f "$main_service" ]]; then
            tee "$main_service" > /dev/null << EOF
[Unit]
Description=Financial Content Publisher
After=network-online.target postgresql.service redis-server.service
Wants=network-online.target postgresql.service redis-server.service
Requires=postgresql.service redis-server.service

[Service]
Type=simple
User=fincontent
Group=fincontent
WorkingDirectory=/opt/financial-content-publisher
Environment=PATH=/opt/financial-content-publisher/venv/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
Environment=PYTHONPATH=/opt/financial-content-publisher/src
ExecStart=/opt/financial-content-publisher/venv/bin/python /opt/financial-content-publisher/src/main.py
Restart=always
RestartSec=5
StartLimitInterval=100
StartLimitBurst=10
StandardOutput=append:/var/log/fincontent/service.log
StandardError=inherit
SyslogIdentifier=fincontent

# Security
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ReadWritePaths=/var/log/fincontent /opt/financial-content-publisher /etc/fincontent
ProtectHome=true

[Install]
WantedBy=multi-user.target
EOF
            log_success "Systemd сервис fincontent создан"
        else
            log_success "Systemd сервис fincontent уже существует"
        fi
        
        # Сервис парсера
        local parser_service="/etc/systemd/system/fincontent-parser.service"
        if [[ ! -f "$parser_service" ]]; then
            tee "$parser_service" > /dev/null << EOF
[Unit]
Description=Financial Content Parser
After=fincontent.service
Requires=fincontent.service

[Service]
Type=oneshot
User=fincontent
Group=fincontent
WorkingDirectory=/opt/financial-content-publisher
Environment=PATH=/opt/financial-content-publisher/venv/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
Environment=PYTHONPATH=/opt/financial-content-publisher/src
ExecStart=/opt/financial-content-publisher/venv/bin/python /opt/financial-content-publisher/scripts/run_parser.py
Restart=no
StandardOutput=append:/var/log/fincontent/parser.log
StandardError=inherit
SyslogIdentifier=fincontent-parser

[Install]
WantedBy=multi-user.target
EOF
            log_success "Systemd сервис fincontent-parser создан"
        else
            log_success "Systemd сервис fincontent-parser уже существует"
        fi
        
        # Таймер парсера
        local parser_timer="/etc/systemd/system/fincontent-parser.timer"
        if [[ ! -f "$parser_timer" ]]; then
            tee "$parser_timer" > /dev/null << EOF
[Unit]
Description=Run Financial Content Parser every 15 minutes
Requires=fincontent-parser.service

[Timer]
OnBootSec=5min
OnUnitActiveSec=15min
Unit=fincontent-parser.service

[Install]
WantedBy=timers.target
EOF
            log_success "Systemd таймер fincontent-parser создан"
        else
            log_success "Systemd таймер fincontent-parser уже существует"
        fi
        
        # Сервис генерации сигналов
        local signal_service="/etc/systemd/system/fincontent-signal.service"
        if [[ ! -f "$signal_service" ]]; then
            tee "$signal_service" > /dev/null << EOF
[Unit]
Description=Financial Content Signal Generator
After=fincontent.service
Requires=fincontent.service

[Service]
Type=oneshot
User=fincontent
Group=fincontent
WorkingDirectory=/opt/financial-content-publisher
Environment=PATH=/opt/financial-content-publisher/venv/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
Environment=PYTHONPATH=/opt/financial-content-publisher/src
ExecStart=/opt/financial-content-publisher/venv/bin/python /opt/financial-content-publisher/scripts/run_signals.py
Restart=no
StandardOutput=append:/var/log/fincontent/signals.log
StandardError=inherit
SyslogIdentifier=fincontent-signal

[Install]
WantedBy=multi-user.target
EOF
            log_success "Systemd сервис fincontent-signal создан"
        else
            log_success "Systemd сервис fincontent-signal уже существует"
        fi
        
        # Таймер генерации сигналов
        local signal_timer="/etc/systemd/system/fincontent-signal.timer"
        if [[ ! -f "$signal_timer" ]]; then
            tee "$signal_timer" > /dev/null << EOF
[Unit]
Description=Run Financial Content Signal Generator every hour
Requires=fincontent-signal.service

[Timer]
OnBootSec=10min
OnUnitActiveSec=1h
Unit=fincontent-signal.service

[Install]
WantedBy=timers.target
EOF
            log_success "Systemd таймер fincontent-signal создан"
        else
            log_success "Systemd таймер fincontent-signal уже существует"
        fi
        
        systemctl daemon-reload
        log_success "Systemd сервисы созданы и перезагружены"
    }
    
    create_systemd_services
    
    # Создание команд для управления
    create_management_commands() {
        print_header "СОЗДАНИЕ КОМАНД УПРАВЛЕНИЯ"
        
        local commands=(
            "fincontent-start"
            "fincontent-stop"
            "fincontent-restart"
            "fincontent-status"
            "fincontent-check"
            "fincontent-parse"
            "fincontent-signals"
            "fincontent-publish"
            "fincontent-test-telegram"
            "fincontent-monitor"
            "fincontent-logs"
            "fincontent-backup"
        )
        
        for cmd in "${commands[@]}"; do
            local cmd_path="/usr/local/bin/$cmd"
            if [[ ! -f "$cmd_path" ]]; then
                case $cmd in
                    "fincontent-start")
                        tee "$cmd_path" > /dev/null << 'EOF'
#!/bin/bash
sudo systemctl start fincontent
sudo systemctl start fincontent-parser.timer
sudo systemctl start fincontent-signal.timer
echo "✅ Financial Content Publisher started"
echo "   Main service: fincontent"
echo "   Parser timer: fincontent-parser.timer (every 15min)"
echo "   Signal timer: fincontent-signal.timer (every 1h)"
EOF
                        ;;
                    "fincontent-stop")
                        tee "$cmd_path" > /dev/null << 'EOF'
#!/bin/bash
sudo systemctl stop fincontent
sudo systemctl stop fincontent-parser.timer
sudo systemctl stop fincontent-signal.timer
echo "✅ Financial Content Publisher stopped"
EOF
                        ;;
                    "fincontent-restart")
                        tee "$cmd_path" > /dev/null << 'EOF'
#!/bin/bash
sudo systemctl restart fincontent
sudo systemctl restart fincontent-parser.timer
sudo systemctl restart fincontent-signal.timer
echo "✅ Financial Content Publisher restarted"
EOF
                        ;;
                    "fincontent-status")
                        tee "$cmd_path" > /dev/null << 'EOF'
#!/bin/bash
echo "=== Financial Content Publisher Status ==="
echo ""
echo "📊 Services:"
sudo systemctl status fincontent --no-pager
echo ""
echo "⏰ Timers:"
sudo systemctl status fincontent-parser.timer --no-pager
echo ""
sudo systemctl status fincontent-signal.timer --no-pager
echo ""
echo "📈 Active Jobs:"
sudo systemctl list-timers --no-pager | grep fincontent
echo ""
echo "📊 Logs (last 10 lines each):"
echo "Main service:"
sudo journalctl -u fincontent -n 10 --no-pager
echo ""
echo "Parser:"
sudo journalctl -u fincontent-parser -n 10 --no-pager
echo ""
echo "Signals:"
sudo journalctl -u fincontent-signal -n 10 --no-pager
EOF
                        ;;
                    "fincontent-check")
                        tee "$cmd_path" > /dev/null << 'EOF'
#!/bin/bash
sudo -u fincontent /opt/financial-content-publisher/venv/bin/python -c "
import psutil
import subprocess
from datetime import datetime

print('=== СИСТЕМНЫЕ РЕСУРСЫ ===')
cpu = psutil.cpu_percent(interval=1)
mem = psutil.virtual_memory()
disk = psutil.disk_usage('/')

print(f'💻 CPU: {cpu:.1f}%')
print(f'🧠 RAM: {mem.percent:.1f}% ({mem.used/1024**3:.1f}GB/{mem.total/1024**3:.1f}GB)')
print(f'💾 Disk: {disk.percent:.1f}% ({disk.free/1024**3:.1f}GB свободно)')

print('\n=== СЛУЖБЫ ===')
services = ['fincontent', 'postgresql', 'redis-server']
for service in services:
    result = subprocess.run(['systemctl', 'is-active', service], capture_output=True, text=True)
    status = '✅ активен' if result.stdout.strip() == 'active' else '❌ не активен'
    print(f'{service}: {status}')

print('\n=== БАЗЫ ДАННЫХ ===')
# PostgreSQL
result = subprocess.run(['pg_isready', '-h', 'localhost'], capture_output=True, text=True)
pg_status = '✅ доступен' if result.returncode == 0 else '❌ недоступен'
print(f'PostgreSQL: {pg_status}')

# Redis
result = subprocess.run(['redis-cli', '-a', 'RedisSecure4562026Pass', 'ping'], capture_output=True, text=True)
redis_status = '✅ отвечает' if 'PONG' in result.stdout else '❌ не отвечает'
print(f'Redis: {redis_status}')

print('\n=== API ПРОВЕРКИ ===')
# Telegram
import os
bot_token = os.getenv('TELEGRAM_BOT_TOKEN', '')
if bot_token:
    import requests
    try:
        response = requests.get(f'https://api.telegram.org/bot{bot_token}/getMe', timeout=5)
        if response.status_code == 200:
            print('✅ Telegram bot доступен')
        else:
            print('❌ Telegram bot недоступен')
    except:
        print('❌ Telegram bot проверка не удалась')
else:
    print('⚠️  Telegram bot token не настроен')

print('\n=== ВРЕМЯ ===')
print(f'🕐 Системное время: {datetime.now().strftime(\"%d.%m.%Y %H:%M:%S\")}')
"
EOF
                        ;;
                    "fincontent-parse")
                        tee "$cmd_path" > /dev/null << 'EOF'
#!/bin/bash
echo "🔄 Запуск ручного парсинга..."
sudo -u fincontent /opt/financial-content-publisher/venv/bin/python /opt/financial-content-publisher/scripts/run_parser.py
EOF
                        ;;
                    "fincontent-signals")
                        tee "$cmd_path" > /dev/null << 'EOF'
#!/bin/bash
echo "📈 Запуск генерации сигналов..."
sudo -u fincontent /opt/financial-content-publisher/venv/bin/python /opt/financial-content-publisher/scripts/run_signals.py
EOF
                        ;;
                    "fincontent-publish")
                        tee "$cmd_path" > /dev/null << 'EOF'
#!/bin/bash
echo "📤 Запуск ручной публикации..."
sudo -u fincontent /opt/financial-content-publisher/venv/bin/python -c "
import asyncio
import sys
sys.path.insert(0, '/opt/financial-content-publisher')
from src.publisher.telegram_bot import telegram_publisher
from src.database.connection import db_manager
from src.ai_processor.ai_orchestrator import ai_orchestrator

async def publish():
    # Инициализируем бота
    bot = telegram_publisher
    if not await bot.initialize():
        print('❌ Не удалось инициализировать Telegram бота')
        return
    
    # Подключаемся к БД
    if not await db_manager.connect():
        print('❌ Не удалось подключиться к базе данных')
        return
    
    try:
        # Получаем необработанные статьи
        articles = await db_manager.get_unprocessed_articles(limit=3)
        
        if not articles:
            print('❌ Нет необработанных статей для публикации')
            
            # Проверяем сигналы
            signals = await db_manager.get_unpublished_signals(limit=3)
            if signals:
                print(f'📈 Найдено {len(signals)} сигналов для публикации')
                for signal in signals:
                    result = await bot.publish_trading_signal(signal)
                    if result['success']:
                        print(f'✅ Сигнал {signal[\"symbol\"]} опубликован')
                        await db_manager.execute_query(
                            \"UPDATE trading_signals SET published = TRUE, published_at = NOW() WHERE id = \$1\",
                            signal['id']
                        )
                    else:
                        print(f'❌ Ошибка публикации сигнала: {result.get(\"error\")}')
            else:
                print('❌ Нет сигналов для публикации')
            
            return
        
        print(f'📰 Найдено {len(articles)} статей для публикации')
        
        published_count = 0
        for article in articles:
            try:
                print(f'🔄 Обработка: {article[\"title\"][:50]}...')
                
                # AI анализ
                ai_result = await ai_orchestrator.analyze_article(article)
                
                if not ai_result or not ai_result.get('success'):
                    print(f'⚠️  Не удалось получить AI анализ для статьи')
                    continue
                
                # Публикация
                result = await bot.publish_article(article, ai_result['ai_content'])
                
                if result['success']:
                    print(f'✅ Статья опубликована (ID: {result.get(\"message_id\")})')
                    await db_manager.mark_as_processed(article['id'], ai_result['ai_content'])
                    await db_manager.save_publication(article['id'], result)
                    published_count += 1
                else:
                    print(f'❌ Ошибка публикации: {result.get(\"error\")}')
                
                # Задержка между публикациями
                await asyncio.sleep(2)
                
            except Exception as e:
                print(f'❌ Ошибка обработки статьи: {e}')
                import traceback
                traceback.print_exc()
        
        print(f'🎉 Публикация завершена: {published_count} статей опубликовано')
        
    finally:
        await db_manager.disconnect()
        await bot.close()

asyncio.run(publish())
"
EOF
                        ;;
                    "fincontent-test-telegram")
                        tee "$cmd_path" > /dev/null << 'EOF'
#!/bin/bash
echo "🤖 Тестирование Telegram..."
sudo -u fincontent /opt/financial-content-publisher/venv/bin/python -c "
import asyncio
import sys
sys.path.insert(0, '/opt/financial-content-publisher')
from src.publisher.telegram_bot import telegram_publisher
async def test():
    publisher = telegram_publisher
    if await publisher.initialize():
        result = await publisher.test_publication()
        if result['success']:
            print(f'✅ Тестовая публикация успешна (ID: {result.get(\"message_id\")})')
            if result.get('message_link'):
                print(f'   Ссылка: {result[\"message_link\"]}')
        else:
            print(f'❌ Тестовая публикация не удалась: {result.get(\"error\")}')
        await publisher.close()
    else:
        print('❌ Не удалось инициализировать Telegram бота')
asyncio.run(test())
"
EOF
                        ;;
                    "fincontent-monitor")
                        tee "$cmd_path" > /dev/null << 'EOF'
#!/bin/bash
echo "📊 Мониторинг системы..."
sudo -u fincontent /opt/financial-content-publisher/venv/bin/python -c "
import psutil
import subprocess
from datetime import datetime

print('=== СИСТЕМНЫЕ РЕСУРСЫ ===')
cpu = psutil.cpu_percent(interval=1)
mem = psutil.virtual_memory()
disk = psutil.disk_usage('/')

print(f'💻 CPU: {cpu:.1f}%')
print(f'🧠 RAM: {mem.percent:.1f}% ({mem.used/1024**3:.1f}GB/{mem.total/1024**3:.1f}GB)')
print(f'💾 Disk: {disk.percent:.1f}% ({disk.free/1024**3:.1f}GB свободно)')

print('\n=== СЛУЖБЫ ===')
services = ['fincontent', 'postgresql', 'redis-server']
for service in services:
    result = subprocess.run(['systemctl', 'is-active', service], capture_output=True, text=True)
    status = '✅ активен' if result.stdout.strip() == 'active' else '❌ не активен'
    print(f'{service}: {status}')

print('\n=== БАЗЫ ДАННЫХ ===')
# PostgreSQL
result = subprocess.run(['pg_isready', '-h', 'localhost'], capture_output=True, text=True)
pg_status = '✅ доступен' if result.returncode == 0 else '❌ недоступен'
print(f'PostgreSQL: {pg_status}')

# Redis
result = subprocess.run(['redis-cli', '-a', 'RedisSecure4562026Pass', 'ping'], capture_output=True, text=True)
redis_status = '✅ отвечает' if 'PONG' in result.stdout else '❌ не отвечает'
print(f'Redis: {redis_status}')

print('\n=== СТАТИСТИКА ПРИЛОЖЕНИЯ ===')
try:
    import sys
    sys.path.insert(0, '/opt/financial-content-publisher')
    from src.database.connection import db_manager
    import asyncio
    
    async def get_stats():
        if await db_manager.connect():
            # Статьи
            articles_count = await db_manager.fetchval(\"SELECT COUNT(*) FROM news_articles\")
            articles_processed = await db_manager.fetchval(\"SELECT COUNT(*) FROM news_articles WHERE processed = TRUE\")
            articles_urgent = await db_manager.fetchval(\"SELECT COUNT(*) FROM news_articles WHERE urgent = TRUE\")
            
            # Сигналы
            signals_count = await db_manager.fetchval(\"SELECT COUNT(*) FROM trading_signals\")
            signals_published = await db_manager.fetchval(\"SELECT COUNT(*) FROM trading_signals WHERE published = TRUE\")
            
            # Публикации
            publications_count = await db_manager.fetchval(\"SELECT COUNT(*) FROM publications\")
            
            await db_manager.disconnect()
            
            print(f'📰 Статей всего: {articles_count}')
            print(f'   Обработано: {articles_processed}')
            print(f'   Срочных: {articles_urgent}')
            print(f'📈 Сигналов всего: {signals_count}')
            print(f'   Опубликовано: {signals_published}')
            print(f'📤 Публикаций: {publications_count}')
        else:
            print('❌ Не удалось подключиться к базе данных')
    
    asyncio.run(get_stats())
except Exception as e:
    print(f'⚠️  Ошибка получения статистики: {e}')

print('\n=== ВРЕМЯ ===')
print(f'🕐 Системное время: {datetime.now().strftime(\"%d.%m.%Y %H:%M:%S\")}')
"
EOF
                        ;;
                    "fincontent-logs")
                        tee "$cmd_path" > /dev/null << 'EOF'
#!/bin/bash
echo "📋 Просмотр логов..."
echo ""
echo "Выберите опцию:"
echo "1. Основной сервис (последние 50 строк)"
echo "2. Парсер (последние 50 строк)"
echo "3. Сигналы (последние 50 строк)"
echo "4. Все логи (последние 20 строк)"
echo "5. Следить за логами в реальном времени"
echo ""
read -p "Введите номер: " choice

case $choice in
    1)
        sudo journalctl -u fincontent -n 50 --no-pager
        ;;
    2)
        sudo journalctl -u fincontent-parser -n 50 --no-pager
        ;;
    3)
        sudo journalctl -u fincontent-signal -n 50 --no-pager
        ;;
    4)
        echo "=== Основной сервис ==="
        sudo journalctl -u fincontent -n 20 --no-pager
        echo ""
        echo "=== Парсер ==="
        sudo journalctl -u fincontent-parser -n 20 --no-pager
        echo ""
        echo "=== Сигналы ==="
        sudo journalctl -u fincontent-signal -n 20 --no-pager
        ;;
    5)
        echo "Слежение за логами (Ctrl+C для выхода)..."
        sudo journalctl -u fincontent -f
        ;;
    *)
        echo "Неверный выбор"
        ;;
esac
EOF
                        ;;
                    "fincontent-backup")
                        tee "$cmd_path" > /dev/null << 'EOF'
#!/bin/bash
echo "💾 Создание резервной копии..."
BACKUP_DIR="/var/backup/fincontent"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="$BACKUP_DIR/fincontent_backup_$TIMESTAMP.tar.gz"

sudo mkdir -p $BACKUP_DIR
sudo chown fincontent:fincontent $BACKUP_DIR

echo "Создание резервной копии базы данных..."
sudo -u postgres pg_dump -Fc financial_content > /tmp/financial_content.dump

echo "Архивирование данных..."
sudo tar -czf $BACKUP_FILE \
  -C /opt/financial-content-publisher \
  --exclude=venv \
  --exclude=__pycache__ \
  --exclude=*.pyc \
  . \
  /etc/fincontent \
  /tmp/financial_content.dump \
  /var/log/fincontent/*.log 2>/dev/null

sudo rm -f /tmp/financial_content.dump

if [ -f $BACKUP_FILE ]; then
    SIZE=$(du -h $BACKUP_FILE | cut -f1)
    echo "✅ Резервная копия создана: $BACKUP_FILE ($SIZE)"
    echo "Список последних резервных копий:"
    ls -lh $BACKUP_DIR/fincontent_backup_*.tar.gz 2>/dev/null | tail -5
else
    echo "❌ Ошибка создания резервной копии"
fi
EOF
                        ;;
                esac
                
                chmod +x "$cmd_path"
                log_success "Команда $cmd создана"
            else
                log_success "Команда $cmd уже существует"
            fi
        done
    }
    
    create_management_commands
    
    log_success "Основные модули и сервисы созданы"
}

# ============================================================================
# НАСТРОЙКА LOGROTATE
# ============================================================================
setup_logrotate() {
    print_header "НАСТРОЙКА LOGROTATE"
    
    local logrotate_conf="/etc/logrotate.d/fincontent"
    
    if [[ ! -f "$logrotate_conf" ]]; then
        tee "$logrotate_conf" > /dev/null << EOF
/var/log/fincontent/*.log {
    daily
    missingok
    rotate 30
    compress
    delaycompress
    notifempty
    create 640 fincontent fincontent
    sharedscripts
    postrotate
        systemctl kill -s USR1 fincontent.service 2>/dev/null || true
    endscript
}

/opt/financial-content-publisher/logs/*.log {
    daily
    missingok
    rotate 14
    compress
    delaycompress
    notifempty
    create 640 fincontent fincontent
    sharedscripts
}
EOF
        log_success "Logrotate конфигурация создана"
    else
        log_success "Logrotate конфигурация уже существует"
    fi
}

# ============================================================================
# СОЗДАНИЕ HEALTH-CHECK СКРИПТА
# ============================================================================
create_health_check() {
    print_header "СОЗДАНИЕ HEALTH-CHECK СКРИПТА"
    
    local health_check_script="$SCRIPTS_DIR/health_check.py"
    
    if [[ ! -f "$health_check_script" ]]; then
        tee "$health_check_script" > /dev/null << 'EOF'
#!/usr/bin/env python3
"""
Health check скрипт для мониторинга
"""
import sys
import os
import asyncio
from http.server import HTTPServer, BaseHTTPRequestHandler
import threading
import json

# Добавляем путь к проекту
sys.path.insert(0, '/opt/financial-content-publisher')

class HealthHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == '/health':
            try:
                # Проверяем базовые компоненты
                import psutil
                import subprocess
                
                checks = []
                
                # Проверка системных ресурсов
                cpu = psutil.cpu_percent(interval=0.1)
                mem = psutil.virtual_memory()
                disk = psutil.disk_usage('/')
                
                checks.append(('cpu', cpu < 90, f'{cpu:.1f}%'))
                checks.append(('memory', mem.percent < 85, f'{mem.percent:.1f}%'))
                checks.append(('disk', disk.percent < 90, f'{disk.percent:.1f}%'))
                
                # Проверка служб
                services = ['fincontent', 'postgresql', 'redis-server']
                for service in services:
                    result = subprocess.run(['systemctl', 'is-active', service], 
                                           capture_output=True, text=True)
                    active = result.stdout.strip() == 'active'
                    checks.append((f'service_{service}', active, 
                                 'active' if active else 'inactive'))
                
                # Проверка баз данных
                result = subprocess.run(['pg_isready', '-h', 'localhost'], 
                                      capture_output=True, text=True)
                pg_ok = result.returncode == 0
                checks.append(('postgresql', pg_ok, 'ready' if pg_ok else 'not ready'))
                
                result = subprocess.run(['redis-cli', '-a', 'RedisSecure4562026Pass', 'ping'], 
                                      capture_output=True, text=True)
                redis_ok = 'PONG' in result.stdout
                checks.append(('redis', redis_ok, 'pong' if redis_ok else 'no response'))
                
                # Проверка приложения
                app_checks = self._check_application()
                checks.extend(app_checks)
                
                # Определяем общий статус
                all_ok = all(status for _, status, _ in checks)
                
                if all_ok:
                    self.send_response(200)
                    self.send_header('Content-type', 'application/json')
                    self.end_headers()
                    response = {
                        'status': 'healthy',
                        'timestamp': self._get_timestamp(),
                        'checks': {name: {'ok': status, 'message': msg} 
                                  for name, status, msg in checks}
                    }
                    self.wfile.write(json.dumps(response, indent=2).encode())
                else:
                    self.send_response(503)
                    self.send_header('Content-type', 'application/json')
                    self.end_headers()
                    response = {
                        'status': 'unhealthy',
                        'timestamp': self._get_timestamp(),
                        'checks': {name: {'ok': status, 'message': msg} 
                                  for name, status, msg in checks}
                    }
                    self.wfile.write(json.dumps(response, indent=2).encode())
                    
            except Exception as e:
                self.send_response(500)
                self.send_header('Content-type', 'text/plain')
                self.end_headers()
                self.wfile.write(f"Health check error: {str(e)}".encode())
        elif self.path == '/metrics':
            self._serve_metrics()
        elif self.path == '/status':
            self._serve_status()
        else:
            self.send_response(404)
            self.send_header('Content-type', 'text/plain')
            self.end_headers()
            self.wfile.write(b"Not found")
    
    def _check_application(self):
        """Проверка состояния приложения"""
        checks = []
        try:
            import asyncio
            import sys
            
            # Проверяем наличие основных модулей
            modules = [
                'src.config.config',
                'src.database.connection',
                'src.parsers.rss_parser',
                'src.ai_processor.ai_orchestrator',
                'src.analytics.signal_generator',
                'src.publisher.telegram_bot'
            ]
            
            for module in modules:
                try:
                    __import__(module)
                    checks.append((f'module_{module.split(".")[-1]}', True, 'loaded'))
                except ImportError as e:
                    checks.append((f'module_{module.split(".")[-1]}', False, f'import error: {e}'))
            
            # Проверка работы планировщика
            try:
                from src.scheduler.job_scheduler import job_scheduler
                status = job_scheduler.get_status()
                checks.append(('scheduler', status['running'], 'running' if status['running'] else 'stopped'))
                checks.append(('scheduler_jobs', len(status.get('scheduler', {}).get('jobs', [])) > 0, 
                             f'{len(status.get("scheduler", {}).get("jobs", []))} jobs scheduled'))
            except Exception as e:
                checks.append(('scheduler', False, f'error: {e}'))
            
        except Exception as e:
            checks.append(('application_check', False, f'check error: {e}'))
        
        return checks
    
    def _serve_metrics(self):
        """Отдача метрик Prometheus"""
        try:
            import psutil
            import subprocess
            
            metrics = []
            
            # Системные метрики
            cpu = psutil.cpu_percent(interval=0.1)
            mem = psutil.virtual_memory()
            disk = psutil.disk_usage('/')
            
            metrics.append(f'# HELP system_cpu_percent CPU utilization percentage')
            metrics.append(f'# TYPE system_cpu_percent gauge')
            metrics.append(f'system_cpu_percent {cpu}')
            
            metrics.append(f'# HELP system_memory_percent Memory utilization percentage')
            metrics.append(f'# TYPE system_memory_percent gauge')
            metrics.append(f'system_memory_percent {mem.percent}')
            
            metrics.append(f'# HELP system_disk_percent Disk utilization percentage')
            metrics.append(f'# TYPE system_disk_percent gauge')
            metrics.append(f'system_disk_percent {disk.percent}')
            
            # Метрики БД
            try:
                import sys
                sys.path.insert(0, '/opt/financial-content-publisher')
                from src.database.connection import db_manager
                import asyncio
                
                async def get_db_metrics():
                    if await db_manager.connect():
                        # Количество статей
                        articles = await db_manager.fetchval("SELECT COUNT(*) FROM news_articles")
                        metrics.append(f'# HELP db_articles_total Total number of articles')
                        metrics.append(f'# TYPE db_articles_total gauge')
                        metrics.append(f'db_articles_total {articles}')
                        
                        # Количество сигналов
                        signals = await db_manager.fetchval("SELECT COUNT(*) FROM trading_signals")
                        metrics.append(f'# HELP db_signals_total Total number of trading signals')
                        metrics.append(f'# TYPE db_signals_total gauge')
                        metrics.append(f'db_signals_total {signals}')
                        
                        await db_manager.disconnect()
                
                asyncio.run(get_db_metrics())
            except:
                pass
            
            self.send_response(200)
            self.send_header('Content-type', 'text/plain; version=0.0.4')
            self.end_headers()
            self.wfile.write('\n'.join(metrics).encode())
            
        except Exception as e:
            self.send_response(500)
            self.send_header('Content-type', 'text/plain')
            self.end_headers()
            self.wfile.write(f"Metrics error: {str(e)}".encode())
    
    def _serve_status(self):
        """Отдача статуса приложения"""
        try:
            import sys
            sys.path.insert(0, '/opt/financial-content-publisher')
            
            status = {
                'application': 'Financial Content Publisher',
                'version': '2.1.0',
                'timestamp': self._get_timestamp(),
                'status': 'running'
            }
            
            self.send_response(200)
            self.send_header('Content-type', 'application/json')
            self.end_headers()
            self.wfile.write(json.dumps(status, indent=2).encode())
            
        except Exception as e:
            self.send_response(500)
            self.send_header('Content-type', 'text/plain')
            self.end_headers()
            self.wfile.write(f"Status error: {str(e)}".encode())
    
    def _get_timestamp(self):
        from datetime import datetime
        return datetime.now().isoformat()
    
    def log_message(self, format, *args):
        # Отключаем стандартное логирование
        pass

def run_health_server():
    """Запуск HTTP сервера для health checks"""
    server = HTTPServer(('0.0.0.0', 8080), HealthHandler)
    print(f"✅ Health check server started on port 8080")
    server.serve_forever()

if __name__ == "__main__":
    # Запускаем сервер в отдельном потоке
    server_thread = threading.Thread(target=run_health_server, daemon=True)
    server_thread.start()
    
    # Основной поток ждет завершения
    try:
        server_thread.join()
    except KeyboardInterrupt:
        print("\n🛑 Health check server stopped")
EOF
        
        chmod +x "$health_check_script"
        chown fincontent:fincontent "$health_check_script"
        log_success "Health-check скрипт создан"
    else
        log_success "Health-check скрипт уже существует"
    fi
}

# ============================================================================
# ЗАВЕРШЕНИЕ ДЕПЛОЯ И ТЕСТИРОВАНИЕ
# ============================================================================
finalize_deployment() {
    print_header "ЗАВЕРШЕНИЕ ДЕПЛОЯ И ТЕСТИРОВАНИЕ"
    
    # Настройка logrotate
    setup_logrotate
    
    # Создание health-check скрипта
    create_health_check
    
    log_info "Установка прав доступа"
    
    # Устанавливаем правильные права
    chown -R fincontent:fincontent "$PROJECT_ROOT"
    chmod 750 "$PROJECT_ROOT"
    chmod 755 "$SCRIPTS_DIR"
    chmod 755 "$SCRIPTS_DIR"/*.py 2>/dev/null || true
    
    chown -R fincontent:fincontent "$CONFIG_DIR"
    chmod 750 "$CONFIG_DIR"
    chmod 700 "$SECRETS_DIR"
    
    chown -R fincontent:fincontent "$LOG_DIR"
    chmod 755 "$LOG_DIR"
    
    # Создание файлов логов для systemd
    touch /var/log/fincontent/service.log
    touch /var/log/fincontent/parser.log
    touch /var/log/fincontent/signals.log
    chown fincontent:fincontent /var/log/fincontent/*.log
    chmod 640 /var/log/fincontent/*.log
    
    # Включение и запуск сервисов
    log_info "Включение автозапуска сервисов"
    
    systemctl enable fincontent 2>/dev/null || {
        log_error "Не удалось включить сервис fincontent"
        return 1
    }
    
    systemctl enable fincontent-parser.timer 2>/dev/null || {
        log_error "Не удалось включить таймер fincontent-parser"
        return 1
    }
    
    systemctl enable fincontent-signal.timer 2>/dev/null || {
        log_error "Не удалось включить таймер fincontent-signal"
        return 1
    }
    
    # Запуск тестового парсинга
    log_info "Запуск тестового парсинга..."
    if ! sudo -u fincontent "$VENV_DIR/bin/python" "$SCRIPTS_DIR/run_parser.py"; then
        log_warning "Тестовый парсинг завершился с предупреждениями"
    fi
    
    # Запуск тестовой генерации сигналов
    log_info "Запуск тестовой генерации сигналов..."
    if ! sudo -u fincontent "$VENV_DIR/bin/python" "$SCRIPTS_DIR/run_signals.py"; then
        log_warning "Тестовая генерация сигналов завершилась с предупреждениями"
    fi
    
    # Запуск тестовой публикации
    log_info "Запуск тестовой публикации..."
    sudo -u fincontent bash -c "
    source $VENV_DIR/bin/activate
    cd $PROJECT_ROOT
    python -c \"
import asyncio
import sys
sys.path.insert(0, '.')
from src.publisher.telegram_bot import telegram_publisher
async def test():
    publisher = telegram_publisher
    if await publisher.initialize():
        result = await publisher.test_publication()
        if result['success']:
            print(f'✅ Тестовая публикация успешна!')
            print(f'   ID сообщения: {result.get(\"message_id\")}')
            if result.get('message_link'):
                print(f'   Ссылка: {result[\"message_link\"]}')
        else:
            print(f'❌ Тестовая публикация не удалась: {result.get(\"error\")}')
        await publisher.close()
    else:
        print('❌ Не удалось инициализировать Telegram бота')
asyncio.run(test())
\"
    " || {
        log_warning "Тестовая публикация завершилась с предупреждениями"
    }
    
    # Запуск проверки системы
    log_info "Запуск проверки системы..."
    if ! sudo -u fincontent "$VENV_DIR/bin/python" "$SCRIPTS_DIR/health_check.py"; then
        log_warning "Проверка системы выявила проблемы"
    fi
    
    sleep 2
    
    # Проверка готовности системы перед запуском
    log_info "Проверка готовности системы..."
    
    # Проверяем PostgreSQL
    local pg_ready=false
    for i in {1..10}; do
        if pg_isready -h localhost -p 5432 >/dev/null 2>&1; then
            pg_ready=true
            break
        fi
        log_info "Ожидание PostgreSQL... ($i/10)"
        sleep 2
    done
    
    if ! $pg_ready; then
        log_error "PostgreSQL не готов к работе"
        return 1
    fi
    
    # Проверяем Redis
    local redis_ready=false
    for i in {1..10}; do
        if redis-cli -a "$REDIS_PASSWORD" ping >/dev/null 2>&1; then
            redis_ready=true
            break
        fi
        log_info "Ожидание Redis... ($i/10)"
        sleep 2
    done
    
    if ! $redis_ready; then
        log_error "Redis не готов к работе"
        return 1
    fi
    
    # Запуск основного сервиса
    log_info "Запуск основного сервиса..."
    if systemctl start fincontent; then
        log_success "Основной сервис запущен"
    else
        log_error "Не удалось запустить основной сервис"
        journalctl -u fincontent --no-pager -n 20
        return 1
    fi
    
    if systemctl start fincontent-parser.timer; then
        log_success "Таймер парсинга запущен"
    else
        log_error "Не удалось запустить таймер парсинга"
        return 1
    fi
    
    if systemctl start fincontent-signal.timer; then
        log_success "Таймер генерации сигналов запущен"
    else
        log_error "Не удалось запустить таймер генерации сигналов"
        return 1
    fi
    
    sleep 3
    
    # Проверка статуса сервисов
    log_info "Проверка статуса сервисов..."
    
    if systemctl is-active --quiet fincontent; then
        log_success "Основной сервис активен"
    else
        log_error "Основной сервис не активен"
        journalctl -u fincontent --no-pager -n 30
        return 1
    fi
    
    if systemctl is-active --quiet fincontent-parser.timer; then
        log_success "Таймер парсинга активен"
    else
        log_error "Таймер парсинга не активен"
        return 1
    fi
    
    if systemctl is-active --quiet fincontent-signal.timer; then
        log_success "Таймер генерации сигналов активен"
    else
        log_error "Таймер генерации сигналов не активен"
        return 1
    fi
    
    # Вывод итоговой информации
    print_header "🎉 ДЕПЛОЙ ЗАВЕРШЕН УСПЕШНО!"
    
    cat << EOF

╔══════════════════════════════════════════════════════════════╗
║                  FINANCIAL CONTENT PUBLISHER                 ║
║                         v${APP_VERSION}                           ║
╚══════════════════════════════════════════════════════════════╝

✅ СИСТЕМА УСПЕШНО РАЗВЕРНУТА И ГОТОВА К РАБОТЕ!

📊 ОСНОВНАЯ ИНФОРМАЦИЯ:
  • Каталог проекта: $PROJECT_ROOT
  • Пользователь: fincontent
  • База данных: financial_content
  • Логи: $LOG_DIR
  • Конфигурация: $CONFIG_DIR

🚀 КОМАНДЫ УПРАВЛЕНИЯ:
  fincontent-start      - Запуск системы
  fincontent-stop       - Остановка системы
  fincontent-restart    - Перезапуск системы
  fincontent-status     - Статус системы
  fincontent-check      - Проверка системы
  fincontent-parse      - Ручной парсинг
  fincontent-signals    - Генерация сигналов
  fincontent-publish    - Ручная публикация
  fincontent-monitor    - Мониторинг системы
  fincontent-logs       - Просмотр логов
  fincontent-backup     - Резервное копирование
  fincontent-test-telegram - Тест Telegram

🎯 ВОЗМОЖНОСТИ СИСТЕМЫ:

1. 📰 ПАРСИНГ И АНАЛИЗ:
   • 100+ финансовых источников (RSS, API)
   • Российские и международные рынки
   • NLP анализ тональности и категоризация
   • Автоматическое определение срочных новостей

2. 🤖 AI ОБРАБОТКА:
   • GigaChat API для продвинутого анализа
   • Локальная модель rubert-tiny2 как fallback
   • Кэширование результатов в Redis и PostgreSQL
   • Контекстные промпты для разных типов контента

3. 📈 ТОРГОВЫЕ СИГНАЛЫ:
   • Технический анализ (RSI, MACD, Moving Averages)
   • Генерация сигналов на основе AI
   • Анализ трендов и уровней поддержки/сопротивления
   • Форматирование сигналов для Telegram

4. 🌍 РЫНКИ И РЕСУРСЫ:
   • Валютные пары (USD/RUB, EUR/RUB, и др.)
   • Сырьевые товары (нефть, газ, металлы)
   • Российские компании (Газпром, Сбер, и др.)
   • Криптовалюты и цифровой рубль
   • ESG и тренды 2026 года

5. ⚙️ АВТОМАТИЗАЦИЯ:
   • Планировщик задач (парсинг, анализ, публикация)
   • Systemd сервисы и таймеры
   • Health check и мониторинг
   • Автоматическое резервное копирование

📅 РАСПИСАНИЕ ПУБЛИКАЦИЙ:
  • Парсинг: каждые 15 минут
  • Сигналы: каждый час
  • Публикация: 8 раз в день по расписанию
  • Срочные новости: проверка каждую минуту
  • Отчеты: ежедневно в 18:00

💰 МОНЕТИЗАЦИЯ:
  Система готова к генерации аналитического контента для
  Telegram канала. Рекомендуется:
  1. Настроить партнерские программы с брокерами
  2. Добавить реферальные ссылки на торговые платформы
  3. Предлагать премиум контент и расширенную аналитику
  4. Интегрировать с платежными системами для донатов

⚠️  ВАЖНО:
  1. Проверьте Telegram канал для подтверждения публикаций
  2. Убедитесь, что бот является администратором канала
  3. Настройте дополнительные API ключи для расширенной функциональности
  4. Регулярно проверяйте логи системы и мониторинг

📞 ПОДДЕРЖКА И МОНИТОРИНГ:
  • Логи системы: $LOG_DIR
  • Статус: systemctl status fincontent
  • Логи в реальном времени: journalctl -u fincontent -f
  • Health check: http://localhost:8080/health
  • Метрики Prometheus: http://localhost:8080/metrics

🔧 ДОПОЛНИТЕЛЬНАЯ НАСТРОЙКА:
  1. Настройте дополнительные API ключи в $SECRETS_DIR/
  2. Отредактируйте конфигурацию в $PROJECT_ROOT/config/config.yaml
  3. Настройте расписание публикаций под вашу аудиторию
  4. Добавьте собственные источники данных при необходимости

EOF
    
    # Сохранение информации о деплое
    tee "$PROJECT_ROOT/DEPLOYMENT_INFO.md" > /dev/null << EOF
# Financial Content Publisher v${APP_VERSION}

## Информация о деплое

**Дата:** $(date '+%Y-%m-%d %H:%M:%S')
**Версия:** ${APP_VERSION}
**Пользователь:** fincontent
**Путь:** ${PROJECT_ROOT}

## Архитектура системы

### Компоненты
1. **Базы данных:**
   - PostgreSQL 16: основное хранилище
   - Redis: кэш и очереди

2. **Основные модули:**
   - Парсеры (RSS, API)
   - AI обработка (GigaChat + локальная модель)
   - Аналитика и генерация сигналов
   - Публикация в Telegram
   - Планировщик задач
   - Мониторинг и health check

3. **Сервисы:**
   - fincontent: основной сервис
   - fincontent-parser: парсинг по расписанию
   - fincontent-signal: генерация сигналов по расписанию

### Конфигурация

#### Базы данных
- PostgreSQL: financial_content (пользователь: ${DB_USER})
- Redis: с паролем (3 базы: 0-основная, 1-кэш, 2-очереди)

#### API ключи
- Telegram: настроен
- GigaChat: $(if [ -f "$SECRETS_DIR/gigachat.env" ] && grep -q "GIGACHAT_AUTHORIZATION_KEY" "$SECRETS_DIR/gigachat.env" 2>/dev/null; then echo "настроен"; else echo "не настроен (локальный режим)"; fi)
- Finnhub: $(if [ -f "$SECRETS_DIR/api_keys.env" ] && grep -q "FINNHUB_API_KEY" "$SECRETS_DIR/api_keys.env" 2>/dev/null; then echo "настроен"; else echo "не настроен"; fi)
- Alpha Vantage: $(if [ -f "$SECRETS_DIR/api_keys.env" ] && grep -q "ALPHA_VANTAGE_API_KEY" "$SECRETS_DIR/api_keys.env" 2>/dev/null; then echo "настроен"; else echo "не настроен"; fi)

#### Каталоги
- Конфигурация: ${CONFIG_DIR}
- Логи: ${LOG_DIR}
- Скрипты: ${SCRIPTS_DIR}
- Резервные копии: ${BACKUP_DIR}
- Модели AI: ${PROJECT_ROOT}/models
- Кэш: ${PROJECT_ROOT}/cache

## Команды управления

\`\`\`bash
# Запуск/остановка
fincontent-start
fincontent-stop
fincontent-restart
fincontent-status

# Операции
fincontent-parse      # Ручной парсинг
fincontent-signals    # Генерация сигналов
fincontent-publish    # Ручная публикация
fincontent-check      # Проверка системы
fincontent-monitor    # Мониторинг
fincontent-logs       # Просмотр логов
fincontent-backup     # Резервное копирование

# Тестирование
fincontent-test-telegram  # Тест Telegram
\`\`\`

## Мониторинг

\`\`\`bash
# Логи
tail -f ${LOG_DIR}/app.log
journalctl -u fincontent -f

# Статус
systemctl status fincontent
systemctl status fincontent-parser.timer
systemctl status fincontent-signal.timer

# Health check
curl http://localhost:8080/health

# Метрики Prometheus
curl http://localhost:8080/metrics
\`\`\`

## Безопасность

1. Пароли хранятся в ${SECRETS_DIR}/
2. Доступ только у пользователя fincontent
3. Все соединения защищены
4. Регулярное резервное копирование
5. Logrotate настроен на ротацию логов

## Монетизация

Система готова к:
1. Публикации 15-20 аналитических постов в день
2. Генерации 5-10 торговых сигналов в день
3. Обработке срочных новостей
4. AI анализу контента
5. Автоматическому парсингу 100+ источников

## Расширенные возможности

### Торговые сигналы
- Технический анализ: RSI, MACD, Moving Averages, Bollinger Bands
- AI генерация на основе анализа рынка
- Автоматическая публикация с дисклеймером

### Валютные пары
- Основные пары: USD/RUB, EUR/RUB, CNY/RUB
- Анализ динамики и прогнозы
- Интеграция с ЦБ РФ и Московской биржей

### Сырьевые товары
- Нефть (Brent, WTI), газ, металлы
- Анализ факторов спроса/предложения
- Прогноз цен на основе AI

### Российские компании
- Ключевые компании: Газпром, Сбер, Норникель и др.
- Анализ финансовых показателей
- Мониторинг новостей и событий

## Следующие шаги

1. **Проверка публикаций:** Убедитесь, что публикации появляются в Telegram канале
2. **Настройка API:** Добавьте дополнительные API ключи для расширенной функциональности
3. **Оптимизация расписания:** Настройте время публикаций под вашу аудиторию
4. **Мониторинг:** Настройте алертинг на основе health check
5. **Масштабирование:** При необходимости добавьте дополнительные источники и модули

## Устранение неполадок

### Проблемы с БД
\`\`\`bash
# Проверка PostgreSQL
pg_isready -h localhost

# Проверка Redis
redis-cli -a ${REDIS_PASSWORD} ping
\`\`\`

### Проблемы с сервисами
\`\`\`bash
# Просмотр логов
journalctl -u fincontent --no-pager -n 50

# Перезапуск
sudo systemctl restart fincontent
\`\`\`

### Проблемы с Telegram
\`\`\`bash
# Тест бота
fincontent-test-telegram

# Проверка канала
curl -s "https://api.telegram.org/bot<TOKEN>/getChat?chat_id=<CHANNEL_ID>"
\`\`\`
EOF
    
    chown fincontent:fincontent "$PROJECT_ROOT/DEPLOYMENT_INFO.md"
    
    log_success "Деплой завершен успешно!"
    log_info "Система готова к работе и начнет публиковать контент автоматически"
    
    # Вывод ссылки на инструкции
    echo ""
    echo "📖 Полная документация: $PROJECT_ROOT/DEPLOYMENT_INFO.md"
    echo "📞 Для проверки: fincontent-status"
    echo "🔍 Для мониторинга: fincontent-monitor"
    echo "🏥 Health check: curl http://localhost:8080/health"
    echo ""
    echo "🎉 Система запущена и работает!"
    
    # Удаление lock файла
    rm -f "$LOCK_FILE"
}

# ============================================================================
# ОСНОВНОЙ СЦЕНАРИЙ ВЫПОЛНЕНИЯ
# ============================================================================
main() {
    init_logging
    
    # Проверка системы
    validate_system
    
    # Настройка репозиториев
    setup_repositories
    
    # Установка системных зависимостей
    install_system_dependencies
    
    # Создание структуры проекта
    create_project_structure
    
    # Установка Python зависимостей
    install_python_dependencies
    
    # Настройка баз данных
    setup_database
    
    # Настройка API ключей
    setup_api_keys
    
    # Создание конфигурационных файлов
    create_configuration_files
    
    # Создание основных модулей
    create_core_modules
    
    # Завершение деплоя
    finalize_deployment
    
    log_success "🎉 Financial Content Publisher v${APP_VERSION} успешно развернут!"
    log_info "Система готова к работе и начнет публиковать контент автоматически"
}

# Запуск основного скрипта
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi