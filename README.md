# Min-DockSpark: Minimal Dockerized Spark for Jupyter

This repository provides a Docker-based setup for a PySpark cluster, allowing you to connect your existing JupyterLab environment on the host machine to a dedicated Spark master.

## Prerequisites

*   **Docker and Docker Compose:** Ensure Docker and Docker Compose are installed on your system.
    *   **Java Development Kit (JDK):** A JDK **version 17 or newer** must be installed on your host machine where JupyterLab is running. PySpark requires a compatible Java Runtime Environment (JRE) to communicate with the Spark cluster. The Spark Docker image `bitnami/spark:3.5.1` is compiled with Java 17, so your host JDK must be at least Java 17. If you do not have a compatible JDK installed, follow the instructions below for your operating system:

        *   **macOS (using Homebrew):**
            If you don't have Homebrew, install it first:
            ```bash
            /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
            ```
            Then install a JDK (e.g., OpenJDK 17):
            ```bash
            brew install openjdk@17
            sudo ln -sfn /opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk /Library/Java/JavaVirtualMachines/openjdk-17.jdk # For OpenJDK 17
            ```
            (Ensure you use OpenJDK 17 or a newer compatible version)

        *   **Linux (using apt for Debian/Ubuntu):**
            ```bash
            sudo apt update
            sudo apt install openjdk-17-jdk
            ```
            (Ensure you use OpenJDK 17 or a newer compatible version for your distribution)

        *   **Windows:**
            Download a JDK installer (e.g., from Oracle, Adoptium, or Azul Zulu) and follow the installation wizard. Ensure you choose a stable version like **JDK 17 or newer**.

*   **JupyterLab:** You should have a working JupyterLab installation on your host machine.
*   **Python Environment:** A Python environment with `pyspark` and `findspark` installed is recommended for your Jupyter kernel.

## Setup

1.  **Clone this repository:**
    ```bash
    git clone <repository-url>
    cd pySpark-Jupyter-setup
    ```

2.  **Start the Spark Cluster:**
    Navigate to the directory containing `docker-compose.yml` and run:
    ```bash
    docker-compose up -d
    ```
    This will start a Spark master and two Spark worker containers.

3.  **Verify Spark UIs:**
    *   You can access the Spark Master UI at `http://localhost:8080`.
    *   You can access Spark Worker 1 UI at `http://localhost:8081`.
    *   You can access Spark Worker 2 UI at `http://localhost:8082`.

## Connecting JupyterLab to Spark

To connect your host JupyterLab to the Spark cluster running in Docker, you need to configure your Jupyter notebook to use the Spark master.

1.  **Set `JAVA_HOME` environment variable on your host machine:**
    Before launching JupyterLab, you must set the `JAVA_HOME` environment variable to point to your JDK installation directory. This allows PySpark to find the Java executable.

    *   **Example for macOS (using Homebrew):**
        ```bash
        export JAVA_HOME=$(/usr/libexec/java_home)
        ```
    *   **Example for Linux:**
        ```bash
        export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64 # Adjust path to your JDK installation
        ```
    *   **Example for Windows (in Command Prompt):**
        ```cmd
        set JAVA_HOME="C:\Program Files\Java\jdk-11.0.1"
        ```
        (Ensure you use the correct path to your JDK installation)

    You might want to add this `export` command to your shell's profile file (e.g., `~/.bashrc`, `~/.zshrc`, `~/.profile`) to make it persistent.

2.  **Install necessary Python packages (if not already installed in your Jupyter environment):**
    ```bash
    pip install findspark
    pip install pyspark==3.5.1
    ```

3.  **Create a new Jupyter Notebook and add the following code to connect to Spark:**

    ```python
    import findspark
    import os

    # Option 1: If JAVA_HOME is set globally in your shell environment
    findspark.init()

    # Option 2: If you want to set JAVA_HOME programmatically within the notebook
    # Uncomment the lines below and replace with your actual JDK path if needed
    # os.environ['JAVA_HOME'] = '/Library/Java/JavaVirtualMachines/openjdk-17.jdk/Contents/Home' # Example for macOS (Java 17)
    # os.environ['JAVA_HOME'] = '/usr/lib/jvm/java-17-openjdk-amd64'    # Example for Linux (Java 17)
    # os.environ['JAVA_HOME'] = 'C:\\Program Files\\Java\\jdk-17.0.1'   # Example for Windows (Java 17)
    # findspark.init() # Call findspark.init() after setting JAVA_HOME


    from pyspark.sql import SparkSession

    # Configure SparkSession to connect to the Dockerized Spark Master
    # The 'spark-master' hostname is resolved by Docker's internal DNS
    # If running on a different network or host, you might need to use the host's IP address
    spark = SparkSession.builder \
        .appName("JupyterPySpark") \
        .master("spark://localhost:7077") \
        .config("spark.executor.memory", "2g") \
        .config("spark.executor.cores", "2") \
        .getOrCreate()

    print("SparkSession created successfully!")
    spark.stop()
    ```
    **Note on `JAVA_HOME` in Python:**
    While it's generally recommended to set `JAVA_HOME` in your shell environment before launching JupyterLab, you can also set it programmatically within your Python script or Jupyter notebook using `os.environ['JAVA_HOME'] = '...'` before calling `findspark.init()`. This can be useful for specific environments or if you manage multiple JDK versions.

    **Note on `spark://localhost:7077`:**
    *   `localhost` refers to your host machine. Since the Docker container's port `7077` is mapped to the host's `7077`, your JupyterLab on the host can directly access the Spark master via `localhost:7077`.
    *   **Note on Spark Master Binding:** The `docker-compose.yml` has been configured with `SPARK_MASTER_OPTS="-Dspark.driver.bindAddress=0.0.0.0"` for the `spark-master` service. This ensures that the Spark master binds to all available network interfaces within the container, making its RPC port (7077) accessible from the host machine.
    *   The `spark.executor.memory` and `spark.executor.cores` configurations in the `SparkSession.builder` should match or be less than the resources allocated to each `spark-worker` in `docker-compose.yml`. In this setup, each worker is configured with 2GB memory and 2 cores.

### CPU Core Allocation and Resource Management

Docker Compose's `cpus` parameter (e.g., `cpus: 2.0`) limits the amount of CPU resources a container can use. It does *not* pin a container to specific physical CPU cores (like "core 1" or "core 2"). This level of fine-grained control over CPU affinity is typically managed by the underlying operating system's scheduler, not directly by Docker Compose, as it's highly dependent on the host system's architecture and kernel. Docker's primary goal is resource isolation and limiting, not direct hardware mapping for individual cores.

In this `docker-compose.yml`:
*   `spark-master` does not have an explicit `cpus` limit, meaning it can use as much CPU as available, though it typically has lower CPU demands.
*   `spark-worker-1` is limited to 2 CPU cores.
*   `spark-worker-2` is limited to 2 CPU cores.

If you have an 8-core machine, for example, the Docker daemon will schedule these containers to run, ensuring that `spark-worker-1` and `spark-worker-2` each get up to 2 cores' worth of processing time. The remaining cores would be available for the `spark-master` and other processes on your host system.

## Current Configuration and Customization

This setup provides a Spark cluster with the following default resource allocations and exposed UIs:

*   **Spark Master:**
    *   No explicit CPU limit in `docker-compose.yml`.
    *   Web UI: `http://localhost:8080`
*   **Spark Worker 1 (`spark-worker-1`):**
    *   Memory: `2G` (`SPARK_WORKER_MEMORY`)
    *   Cores: `2` (`SPARK_WORKER_CORES` and Docker `cpus: 2.0`)
    *   Web UI: `http://localhost:8081`
*   **Spark Worker 2 (`spark-worker-2`):**
    *   Memory: `2G` (`SPARK_WORKER_MEMORY`)
    *   Cores: `2` (`SPARK_WORKER_CORES` and Docker `cpus: 2.0`)
    *   Web UI: `http://localhost:8082`

To modify these settings, edit the `docker-compose.yml` file. You can adjust `SPARK_WORKER_MEMORY`, `SPARK_WORKER_CORES`, and the Docker `cpus` parameter for each worker service to suit your system's resources and workload requirements. Remember to `docker-compose down` and `docker-compose up -d` after making changes to apply them.

## Troubleshooting

### `localhost:7077 not reachable` or `Connection refused`

If you encounter issues connecting to `spark://localhost:7077` from your JupyterLab, consider the following:

1.  **Restart Docker Containers:**
    After any changes to `docker-compose.yml` or if you suspect a connectivity issue, always restart your Docker containers:
    ```bash
    docker-compose down
    docker-compose up -d
    ```

2.  **Verify Docker Containers are Running:**
    Ensure your Spark master container is up and healthy.
    ```bash
    docker ps
    ```
    Look for `spark-master` and confirm its `STATUS` is `Up`.

3.  **Check Spark Master Logs:**
    Examine the logs of the Spark master container for any errors or binding issues.
    ```bash
    docker logs spark-master
    ```

4.  **Firewall (Highly Suspect if 8080 works but 7077 doesn't):**
    A firewall on your host machine is very likely blocking the connection to port `7077`. While port `8080` (Spark UI) might be open, `7077` (Spark RPC) could be blocked. Ensure that port `7077` (and `8080` for the UI) is open for incoming connections. You can test port connectivity from your host using `netcat` (nc) or `telnet`:
    ```bash
    nc -vz localhost 7077
    ```
    A successful connection will show "succeeded!" or similar. If it hangs or shows "Connection refused", the port is blocked or not listening.

5.  **Network Configuration (Advanced):**
    In some complex network setups, `localhost` might not resolve correctly to the Docker host. If the above steps don't resolve the issue, you might need to use your host machine's actual IP address instead of `localhost` in the `spark://` URL. You can find your host's IP address using `ifconfig` (macOS/Linux) or `ipconfig` (Windows).

## Stopping the Spark Cluster

To stop and remove the Docker containers, run:
```bash
docker-compose down
