#!/bin/bash

# AWS Lambda Layer Builder ve Export Script
# Bu script Dockerfile'ı build eder ve layer'ı zip olarak export eder

set -e  # Hata durumunda script'i durdur

# Renkli output için
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Fonksiyonlar
log_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

log_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

log_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

log_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Script başlangıcı
echo "🚀 AWS Lambda Layer Builder"
echo "=============================="

# Gerekli dosyaların kontrolü
if [ ! -f "Dockerfile" ]; then
    log_error "Dockerfile bulunamadı! Script'i Dockerfile'ın bulunduğu dizinde çalıştırın."
    exit 1
fi

if [ ! -f "requirements.txt" ]; then
    log_error "requirements.txt bulunamadı! Lütfen requirements.txt dosyasını oluşturun."
    exit 1
fi

log_info "Gerekli dosyalar kontrol edildi"

# Değişkenler
IMAGE_NAME="lambda-layer-builder"
CONTAINER_NAME="lambda-layer-temp"
OUTPUT_DIR="layer_output"
ZIP_NAME="lambda-layer-$(date +%Y%m%d_%H%M%S).zip"

# Temizlik fonksiyonu
cleanup() {
    log_info "Temizlik yapılıyor..."
    docker rm -f $CONTAINER_NAME 2>/dev/null || true
    rm -rf $OUTPUT_DIR 2>/dev/null || true
}

# Interrupt signal yakalandığında temizlik yap
trap cleanup EXIT INT TERM

# 1. Docker image'ını build et
log_info "Docker image build ediliyor..."
if docker build --platform linux/amd64 -t $IMAGE_NAME . ; then
    log_success "Docker image başarıyla build edildi"
else
    log_error "Docker build başarısız!"
    exit 1
fi

# 2. Container'ı çalıştır
log_info "Container başlatılıyor..."
if docker run -d --name $CONTAINER_NAME $IMAGE_NAME sleep 30 ; then
    log_success "Container başlatıldı"
else
    log_error "Container başlatılamadı!"
    exit 1
fi

# 3. Output dizinini oluştur
mkdir -p $OUTPUT_DIR

# 4. Layer dosyalarını container'dan kopyala
log_info "Layer dosyaları kopyalanıyor..."
if docker cp $CONTAINER_NAME:/opt/python $OUTPUT_DIR/ ; then
    log_success "Dosyalar başarıyla kopyalandı"
else
    log_error "Dosya kopyalama başarısız!"
    exit 1
fi

# 5. Zip dosyasını oluştur
log_info "ZIP dosyası oluşturuluyor..."
cd $OUTPUT_DIR
if zip -r ../$ZIP_NAME python/ -q ; then
    cd ..
    log_success "ZIP dosyası oluşturuldu: $ZIP_NAME"
else
    cd ..
    log_error "ZIP oluşturma başarısız!"
    exit 1
fi

# 6. Dosya boyutunu göster
FILE_SIZE=$(du -h $ZIP_NAME | cut -f1)
log_info "Layer dosya boyutu: $FILE_SIZE"

# 7. ZIP içeriğini kontrol et
log_info "ZIP içeriği kontrol ediliyor..."
echo "📋 İlk 15 dosya:"
unzip -l $ZIP_NAME | head -20

# 8. Layer bilgilerini göster
echo ""
echo "📦 LAYER BİLGİLERİ"
echo "=================="
echo "🗂️  Dosya adı     : $ZIP_NAME"
echo "📊 Boyut         : $FILE_SIZE"
echo "🏗️  Platform      : linux/amd64"
echo "🐍 Runtime       : Python 3.12"
echo "📁 Dizin yapısı  : python/"

# 9. AWS Upload talimatları
echo ""
echo "🎯 AWS CONSOLE'DA UPLOAD TALİMATLARI"
echo "===================================="
echo "1. AWS Console → Lambda → Layers → Create layer"
echo "2. Layer name: İstediğiniz ismi girin"
echo "3. Upload: '$ZIP_NAME' dosyasını seçin"
echo "4. Compatible runtimes: Python 3.12"
echo "5. Compatible architectures: x86_64"
echo ""

# AWS CLI komutu
echo "🖥️  AWS CLI İLE UPLOAD:"
echo "aws lambda publish-layer-version \\"
echo "  --layer-name my-python-layer \\"
echo "  --zip-file fileb://$ZIP_NAME \\"
echo "  --compatible-runtimes python3.12 \\"
echo "  --compatible-architectures x86_64"

log_success "Lambda layer başarıyla hazırlandı!"

# Manuel temizlik çağırma
cleanup