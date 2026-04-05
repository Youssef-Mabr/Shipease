# Use Python 3.10 slim image
FROM python:3.10-slim

# Set working directory
WORKDIR /app

# Copy requirements and install dependencies
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy application files
COPY ml_api_server_geographic.py .
COPY calculate_distances.py .
COPY pricing_factors.py .
COPY ml_model/ ./ml_model/

# Expose port (Cloud Run will set PORT env variable)
EXPOSE 8080

# Run the application
CMD exec gunicorn --bind :$PORT --workers 1 --threads 8 --timeout 0 ml_api_server_geographic:app
