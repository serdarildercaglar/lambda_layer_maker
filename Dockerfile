# AWS Lambda için resmi Python 3.12 imajı
FROM public.ecr.aws/lambda/python:3.10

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

