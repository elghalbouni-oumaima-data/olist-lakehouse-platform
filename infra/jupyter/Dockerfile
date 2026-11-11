
FROM python:3.11-slim

WORKDIR /workspace

RUN pip install --no-cache-dir \
    jupyterlab \
    pandas \
    numpy \
    matplotlib \
    seaborn \
    boto3 \
    s3fs \
    pyarrow \
    deltalake \
    duckdb \
    kaggle

EXPOSE 8888

CMD ["jupyter", "lab", "--ip=0.0.0.0", "--port=8888", "--no-browser", "--allow-root"]
