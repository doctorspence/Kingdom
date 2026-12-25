@echo off
setlocal
cd /d "%~dp0"
echo === Image to Video: one-time install ===
echo.
where nvidia-smi >nul 2>nul
if errorlevel 1 (
  echo No NVIDIA graphics card driver found. This tool needs an NVIDIA card.
  echo Install the latest driver from nvidia.com and try again.
  pause & exit /b 1
)
echo Your graphics card:
nvidia-smi --query-gpu=name,memory.total --format=csv,noheader
echo.
set "PY="
for %%V in (3.12 3.11 3.13) do (
  if not defined PY ( py -%%V -c "import sys" >nul 2>nul && set "PY=py -%%V" )
)
if not defined PY (
  echo Python 3.11, 3.12 or 3.13 was not found.
  echo Install Python 3.12 from python.org, tick "Add python.exe to PATH", then run this again.
  pause & exit /b 1
)
echo Using %PY%
if not exist ".venv\Scripts\python.exe" %PY% -m venv .venv || (echo Could not create .venv & pause & exit /b 1)
set "VPY=.venv\Scripts\python.exe"
"%VPY%" -m pip install --upgrade pip
echo.
echo Installing PyTorch with NVIDIA support (about 3 GB)...
rem cu126 builds still include older cards (GTX 10xx / Pascal); cu128+ builds dropped them.
"%VPY%" -m pip install torch --index-url https://download.pytorch.org/whl/cu126 || (echo PyTorch install failed & pause & exit /b 1)
"%VPY%" -c "import torch,sys; sys.exit(0 if torch.cuda.is_available() and torch.ones(1,device='cuda').sum().item()==1 else 1)" >nul 2>nul
if errorlevel 1 (
  echo That PyTorch does not support this card. Installing an older version that does...
  "%VPY%" -m pip install "torch==2.7.1" --index-url https://download.pytorch.org/whl/cu126 || (echo PyTorch install failed & pause & exit /b 1)
)
echo.
echo Installing the rest...
"%VPY%" -m pip install -r requirements.txt || (echo Install failed & pause & exit /b 1)
echo.
"%VPY%" -c "import torch; print('Graphics card ready:', torch.cuda.is_available())"
echo.
echo Done. Now double-click "2 - Start video maker.cmd".
echo (The first video downloads the AI model, about 28 GB, into the "models" folder.)
pause
