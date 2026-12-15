# Python-каркас конкурентных тестов

## Установка

```bash
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

PowerShell:

```powershell
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

## Запуск

```bash
python run.py probe
python run.py reserve --workers 10 --iterations 20
python run.py queue --workers 8 --iterations 20
python run.py payment --iterations 20
```

Подключение задаётся переменной:

```bash
export LAB_DATABASE_URL='postgresql://course:course@localhost:5413/sql_course'
```

Команды `reserve`, `queue` и `payment` начнут работать после создания функции с соответствующей сигнатурой из `student/concurrency/contracts.md`.

## Что уже реализовано

- отдельное соединение каждого работника
- синхронный старт через `Barrier`
- таймауты
- сбор значения, SQLSTATE и времени
- повтор сценария
- проверки состояния после завершения

## Что реализует студент

- выбранную серверную операцию
- небезопасный сценарий с дополнительной контрольной точкой
- при необходимости политику повторов
- дополнительные проверки инварианта

Случайные задержки допустимы только как дополнение. Для воспроизведения конкретной коллизии используйте `Checkpoints` из `labtest.parallel`.
