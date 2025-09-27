
# AWS Lambda Layer Builder

AWS Lambda fonksiyonlarınız için Python paketlerini içeren layer oluşturmak için Docker tabanlı bir çözüm.

## 📋 Genel Bakış

Bu araç, AWS Lambda layer'larını Docker container kullanarak oluşturmanıza olanak sağlar. Python bağımlılıklarınızı AWS Lambda runtime environment'ına uygun şekilde paketler ve ZIP formatında export eder.

## 🔧 Gereksinimler

* **Docker** (v20.10.10 veya üzeri)
* **Docker Desktop** (Windows/Mac için)
* **Bash shell** (Linux/Mac/WSL)
* **zip** komutu (çoğu sistemde varsayılan olarak mevcut)

## 📁 Dosya Yapısı

Çalışma dizininizde aşağıdaki dosyalar bulunmalıdır:

```
your-layer-project/
├── Dockerfile
├── requirements.txt
└── lambda_layer_export.sh
```

## 📦 Dosya İçerikleri

### 1. Dockerfile

```dockerfile
# AWS Lambda için resmi Python 3.12 imajı
FROM public.ecr.aws/lambda/python:3.12

# Çalışma dizinini ayarla
WORKDIR /opt

# Requirements dosyasını kopyala
COPY requirements.txt .

# Gerekli klasörü oluştur
RUN mkdir -p /opt/python

# Python bağımlılıklarını /opt/python altına kur
RUN pip install --no-cache-dir -r requirements.txt -t /opt/python

# Gereksiz dosyaları temizle (boyutu küçültmek için)
RUN find /opt/python -type d -name "__pycache__" -exec rm -rf {} + \
 && find /opt/python -type f -name "*.pyc" -delete \
 && find /opt/python -type f -name "*.pyo" -delete \
 && find /opt/python -type d -name "*.dist-info" -exec rm -rf {} + || true

# zip işlemi için zip yüklü değil; bunu host üzerinden yapacağız
CMD ["bash"]
```

### 2. requirements.txt (Örnek)

```txt
requests==2.31.0
boto3==1.34.90
pandas==2.0.3
numpy==1.24.3
beautifulsoup4==4.12.2
```

### 3. lambda_layer_export.sh

Script dosyasını yukarıdaki artifaktten kopyalayın.

## 🚀 Kullanım

### Adım 1: Dosyaları Hazırlayın

1. Boş bir dizin oluşturun
2. Yukarıdaki 3 dosyayı oluşturun
3. `requirements.txt` dosyasına ihtiyacınız olan Python paketlerini ekleyin

### Adım 2: Script'i Çalıştırılabilir Yapın

```bash
chmod +x lambda_layer_export.sh
```

### Adım 3: Layer'ı Oluşturun

```bash
./lambda_layer_export.sh
```

### Adım 4: Çıktıyı Kontrol Edin

Script başarılı olursa şu çıktıyı göreceksiniz:

```
✅ Lambda layer başarıyla hazırlandı!
🗂️  Dosya adı     : lambda-layer-20250602_143052.zip
📊 Boyut         : 25M
🐍 Runtime       : Python 3.12
```

## ☁️ AWS'ye Upload Etme

### AWS Console ile:

1. **AWS Console** → **Lambda** → **Layers** → **Create layer**
2. **Layer name** : İstediğiniz ismi girin
3. **Upload** : Oluşturulan ZIP dosyasını seçin
4. **Compatible runtimes** : `Python 3.12` seçin !!! Docker image da yer alan base image ın runtime ına göre burayı değiştirin.
5. **Compatible architectures** : `x86_64` seçin
6. **Create** butonuna tıklayın

### AWS CLI ile:

```bash
aws lambda publish-layer-version \
  --layer-name my-python-layer \
  --zip-file fileb://lambda-layer-20250602_143052.zip \
  --compatible-runtimes python3.12 \
  --compatible-architectures x86_64
```

## 🔍 Lambda Fonksiyonunda Kullanım

1. **Lambda Console** → Fonksiyonunuzu seçin
2. **Layers** → **Add a layer**
3. **Custom layers** → Oluşturduğunuz layer'ı seçin
4. **Add** butonuna tıklayın

## 📊 Boyut Optimizasyonu

Script otomatik olarak şu optimizasyonları yapar:

* `__pycache__` klasörlerini siler
* `.pyc` ve `.pyo` dosyalarını temizler
* Gereksiz metadata'ları kaldırır
* `--no-cache-dir` ile pip cache'i kullanmaz

## ⚠️ Önemli Notlar

### Layer Limitleri

* **Maksimum boyut** : 250 MB (unzipped)
* **Maksimum layer sayısı** : Fonksiyon başına 5 adet

### Runtime Uyumluluğu

* Bu layer sadece **Python 3.12** runtime'ı ile uyumludur
* Farklı Python versiyonları için Dockerfile'daki image'ı değiştirin:
  * Python 3.10: `public.ecr.aws/lambda/python:3.10`
  * Python 3.11: `public.ecr.aws/lambda/python:3.11`

### Platform Uyumluluğu

* Layer **x86_64** architecture için oluşturulur
* ARM64 için `--platform linux/arm64` kullanın

## 🐛 Sorun Giderme

### Docker Build Hatası

```bash
# Docker daemon'ın çalıştığını kontrol edin
docker --version
docker ps
```

### Permission Denied

```bash
# Script'i çalıştırılabilir yapın
chmod +x lambda_layer_export.sh
```

### Büyük Dosya Boyutu

* Gereksiz paketleri `requirements.txt`'den çıkarın
* Sadece ihtiyacınız olan paketleri dahil edin
* `pip install --no-deps` kullanarak bağımlılıkları kontrol edin

### Layer Import Hatası

Lambda fonksiyonunuzda:

```python
# Layer'dan import etme
import requests  # Layer'dan gelir
import boto3     # Layer'dan gelir

def lambda_handler(event, context):
    response = requests.get('https://api.example.com')
    return response.json()
```

## 🎯 Best Practices

1. **Versioning** : Layer isimlerinize versiyon ekleyin (`my-layer-v1.2`)
2. **Documentation** : Layer'ınızın içerdiği paketleri dokümante edin
3. **Testing** : Layer'ı Lambda'da test edin
4. **Security** : Güvenlik güncellemeleri için layer'ları düzenli güncelleyin
5. **Size Management** : Sadece gerekli paketleri dahil edin

## 📚 Faydalı Linkler

* [AWS Lambda Layers Documentation](https://docs.aws.amazon.com/lambda/latest/dg/configuration-layers.html)
* [Lambda Python Runtime](https://docs.aws.amazon.com/lambda/latest/dg/lambda-python.html)
* [Lambda Deployment Package Size Limits](https://docs.aws.amazon.com/lambda/latest/dg/gettingstarted-limits.html)
