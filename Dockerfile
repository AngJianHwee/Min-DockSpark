# Dockerfile (Corrected)
FROM bitnami/spark:3.5.1

# Switch to root user to have permissions for installation
USER root

# First, copy your local requirements.txt file to a location inside the image
COPY requirements.txt /opt/bitnami/spark/requirements.txt

# Now, with the file in place, install pip and then use the requirements file
RUN install_packages python3-pip && \
    pip install --no-cache-dir -r /opt/bitnami/spark/requirements.txt

# Switch back to the non-root spark user for good practice
USER 1001