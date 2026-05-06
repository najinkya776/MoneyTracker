# MoneyTracker Backend — Dev Setup Script
Write-Host "Setting up MoneyTracker backend..." -ForegroundColor Cyan

# Create virtual environment
python -m venv venv
Write-Host "Virtual environment created." -ForegroundColor Green

# Activate and install
.\venv\Scripts\Activate.ps1
pip install -r requirements.txt

# Copy env file
if (-not (Test-Path ".env")) {
    Copy-Item ".env.example" ".env"
    Write-Host ".env created from .env.example — update your credentials!" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Setup complete! Next steps:" -ForegroundColor Green
Write-Host "  1. Edit backend\.env with your PostgreSQL and Firebase credentials"
Write-Host "  2. Download firebase-credentials.json from Firebase Console"
Write-Host "  3. Start PostgreSQL and run: uvicorn app.main:app --reload"
Write-Host "  4. API docs at: http://localhost:8000/docs"
