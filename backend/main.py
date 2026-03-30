"""
Flodo Task Manager - FastAPI Backend
=====================================
This is the main server file. It creates a REST API
that the Flutter app talks to for all task operations.
"""

import asyncio
from datetime import date, timedelta
from typing import Optional
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
import databases
import sqlalchemy
import logging

# ── Setup logging ─────────────────────────────────────────────────────────────
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# ── Database Setup ─────────────────────────────────────────────────────────────
# SQLite database stored locally in a file called tasks.db
DATABASE_URL = "sqlite:///./tasks.db"
database = databases.Database(DATABASE_URL)
metadata = sqlalchemy.MetaData()

# Define the tasks table schema (columns)
tasks_table = sqlalchemy.Table(
    "tasks",
    metadata,
    sqlalchemy.Column("id", sqlalchemy.Integer, primary_key=True, autoincrement=True),
    sqlalchemy.Column("title", sqlalchemy.String(200), nullable=False),
    sqlalchemy.Column("description", sqlalchemy.Text, default=""),
    sqlalchemy.Column("due_date", sqlalchemy.String(10), nullable=False),   # stored as "YYYY-MM-DD"
    sqlalchemy.Column("status", sqlalchemy.String(20), default="To-Do"),    # To-Do | In Progress | Done
    sqlalchemy.Column("blocked_by_id", sqlalchemy.Integer, nullable=True),  # optional FK
    sqlalchemy.Column("is_recurring", sqlalchemy.Boolean, default=False),
    sqlalchemy.Column("recur_interval", sqlalchemy.String(10), nullable=True),  # "Daily" | "Weekly"
    sqlalchemy.Column("sort_order", sqlalchemy.Integer, default=0),
)

engine = sqlalchemy.create_engine(DATABASE_URL, connect_args={"check_same_thread": False})
metadata.create_all(engine)  # Creates the table if it doesn't exist yet

# ── FastAPI App ────────────────────────────────────────────────────────────────
app = FastAPI(title="Flodo Task Manager API", version="1.0.0")

# Allow Flutter (running on any host/port) to call this API
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ── Pydantic Models (Data Shapes) ──────────────────────────────────────────────
# These define what data the API expects to receive and return

class TaskCreate(BaseModel):
    """Shape of data needed to CREATE a new task."""
    title: str
    description: str = ""
    due_date: str                        # "YYYY-MM-DD"
    status: str = "To-Do"
    blocked_by_id: Optional[int] = None
    is_recurring: bool = False
    recur_interval: Optional[str] = None  # "Daily" or "Weekly"

class TaskUpdate(BaseModel):
    """Shape of data needed to UPDATE an existing task."""
    title: Optional[str] = None
    description: Optional[str] = None
    due_date: Optional[str] = None
    status: Optional[str] = None
    blocked_by_id: Optional[int] = None
    is_recurring: Optional[bool] = None
    recur_interval: Optional[str] = None
    sort_order: Optional[int] = None

class TaskResponse(BaseModel):
    """Shape of data returned to the Flutter app."""
    id: int
    title: str
    description: str
    due_date: str
    status: str
    blocked_by_id: Optional[int]
    is_recurring: bool
    recur_interval: Optional[str]
    sort_order: int

# ── Lifecycle Events ───────────────────────────────────────────────────────────
@app.on_event("startup")
async def startup():
    await database.connect()
    logger.info("✅ Database connected")

@app.on_event("shutdown")
async def shutdown():
    await database.disconnect()

# ── Helper: Simulate 2-second processing delay ─────────────────────────────────
async def simulate_processing():
    """Simulates backend processing delay (requirement from assignment)."""
    await asyncio.sleep(2)

# ── Helper: Build next recurrence date ────────────────────────────────────────
def next_due_date(current_date_str: str, interval: str) -> str:
    """Given a date string and interval, returns the next recurrence date."""
    current = date.fromisoformat(current_date_str)
    if interval == "Daily":
        next_date = current + timedelta(days=1)
    elif interval == "Weekly":
        next_date = current + timedelta(weeks=1)
    else:
        next_date = current + timedelta(days=1)
    return next_date.isoformat()

# ── Routes ─────────────────────────────────────────────────────────────────────

@app.get("/")
async def root():
    return {"message": "Flodo Task Manager API is running!"}

@app.get("/tasks", response_model=list[TaskResponse])
async def get_all_tasks():
    """Returns all tasks ordered by sort_order, then id."""
    query = tasks_table.select().order_by(
        tasks_table.c.sort_order.asc(),
        tasks_table.c.id.asc()
    )
    rows = await database.fetch_all(query)
    return [dict(row) for row in rows]

@app.post("/tasks", response_model=TaskResponse, status_code=201)
async def create_task(task: TaskCreate):
    """Creates a new task. Simulates 2-second delay as required."""
    await simulate_processing()

    # Validate status value
    valid_statuses = ["To-Do", "In Progress", "Done"]
    if task.status not in valid_statuses:
        raise HTTPException(status_code=400, detail=f"Status must be one of {valid_statuses}")

    # Get the current max sort_order so new task goes to bottom
    max_order_query = sqlalchemy.select(sqlalchemy.func.max(tasks_table.c.sort_order))
    max_order = await database.fetch_val(max_order_query) or 0

    query = tasks_table.insert().values(
        title=task.title,
        description=task.description,
        due_date=task.due_date,
        status=task.status,
        blocked_by_id=task.blocked_by_id,
        is_recurring=task.is_recurring,
        recur_interval=task.recur_interval,
        sort_order=max_order + 1,
    )
    task_id = await database.execute(query)

    # Return the newly created task
    created = await database.fetch_one(
        tasks_table.select().where(tasks_table.c.id == task_id)
    )
    return dict(created)

@app.get("/tasks/{task_id}", response_model=TaskResponse)
async def get_task(task_id: int):
    """Returns a single task by its ID."""
    task = await database.fetch_one(
        tasks_table.select().where(tasks_table.c.id == task_id)
    )
    if not task:
        raise HTTPException(status_code=404, detail="Task not found")
    return dict(task)

@app.put("/tasks/{task_id}", response_model=TaskResponse)
async def update_task(task_id: int, task_update: TaskUpdate):
    """
    Updates an existing task. Simulates 2-second delay.
    SPECIAL LOGIC: If a recurring task is marked Done, 
    automatically creates the next occurrence.
    """
    # Check task exists
    existing = await database.fetch_one(
        tasks_table.select().where(tasks_table.c.id == task_id)
    )
    if not existing:
        raise HTTPException(status_code=404, detail="Task not found")

    await simulate_processing()

    # Build update dictionary (only include fields that were provided)
    update_data = {k: v for k, v in task_update.dict().items() if v is not None}

    if update_data:
        query = (
            tasks_table.update()
            .where(tasks_table.c.id == task_id)
            .values(**update_data)
        )
        await database.execute(query)

    # ── Recurring Logic ────────────────────────────────────────────────────────
    # If the task was just marked "Done" AND it's recurring,
    # create a new copy with the next due date.
    existing_dict = dict(existing)
    is_now_done = task_update.status == "Done"
    was_recurring = existing_dict.get("is_recurring", False)
    interval = task_update.recur_interval or existing_dict.get("recur_interval")

    if is_now_done and was_recurring and interval:
        logger.info(f"🔁 Task {task_id} is recurring ({interval}). Creating next occurrence...")
        next_date = next_due_date(
            task_update.due_date or existing_dict["due_date"],
            interval
        )
        max_order_query = sqlalchemy.select(sqlalchemy.func.max(tasks_table.c.sort_order))
        max_order = await database.fetch_val(max_order_query) or 0

        new_task_query = tasks_table.insert().values(
            title=existing_dict["title"],
            description=existing_dict["description"],
            due_date=next_date,
            status="To-Do",           # Reset to To-Do for the new occurrence
            blocked_by_id=existing_dict["blocked_by_id"],
            is_recurring=True,
            recur_interval=interval,
            sort_order=max_order + 1,
        )
        await database.execute(new_task_query)
        logger.info(f"✅ Created recurring task with due date {next_date}")

    # Return updated task
    updated = await database.fetch_one(
        tasks_table.select().where(tasks_table.c.id == task_id)
    )
    return dict(updated)

@app.delete("/tasks/{task_id}", status_code=204)
async def delete_task(task_id: int):
    """Deletes a task. Also clears any 'blocked_by' references to it."""
    task = await database.fetch_one(
        tasks_table.select().where(tasks_table.c.id == task_id)
    )
    if not task:
        raise HTTPException(status_code=404, detail="Task not found")

    # Clear references from other tasks that were blocked by this one
    await database.execute(
        tasks_table.update()
        .where(tasks_table.c.blocked_by_id == task_id)
        .values(blocked_by_id=None)
    )

    await database.execute(
        tasks_table.delete().where(tasks_table.c.id == task_id)
    )
    return None
