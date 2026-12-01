# IrisLab

IrisLab analyzes iris color from portrait images using local MediaPipe inference, Python, and a native C++ color-distance library.

## Installation

### Configure the IrisLab Conda Channel

Add the IrisLab channel hosted on prefix.dev to your Conda configuration. The package channel is public, so installation does not require a token:

```bash
conda config --add channels "https://prefix.dev/valentintwin1206/irislab"
conda config --add channels conda-forge
conda config --set channel_priority strict
```

### Install IrisLab

#### From a Consumer Environment File

Install the published package from a consumer environment. No CMake build is
needed: `irislab-tools` includes the compiled extension, and Conda installs its
exact `libirislab` dependency automatically. Create an environment file such as
`irislab-consumer.yml`:

```yaml
name: irislab-consumer

channels:
  - https://prefix.dev/valentintwin1206/irislab
  - conda-forge
  - nodefaults

dependencies:
  - python=3.12
  - irislab-tools=0.0.1
  - pip
  - pip:
      - mediapipe==0.10.35
```

Create and activate the environment:

```bash
conda env create --file irislab-consumer.yml
conda activate irislab-consumer
```

MediaPipe is installed from PyPI. To analyze images, also download the Face Landmarker model as [described below](#download-the-face-landmarker-model).


#### From Scratch

Install the IrisLab Conda packages directly from IrisLab Conda channel using `conda` in your terminal:

```bash
conda install irislab-tools=0.0.1 \
  -c https://prefix.dev/valentintwin1206/irislab \
  -c conda-forge
```

> Conda installs `libirislab` automatically as a dependency.

## Usage

### Analyze an Image

```bash
irislab --image samples/blue-eyes.png
```

### Use the Python API

```python
from pathlib import Path
from irislab import analyze

result = analyze(Path("samples/blue-eyes.png"))
print(result.eye_color)
print(result.delta_e)
```

### Download the Face Landmarker Model

IrisLab requires a local MediaPipe Face Landmarker model. Download it and set its path:

```bash
mkdir -p models
curl -fL \
  https://storage.googleapis.com/mediapipe-models/face_landmarker/face_landmarker/float16/1/face_landmarker.task \
  -o models/face_landmarker.task
export IRISLAB_MODEL_PATH="$PWD/models/face_landmarker.task"
```
