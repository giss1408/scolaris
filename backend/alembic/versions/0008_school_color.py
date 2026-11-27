"""the app colour a school chooses

Revision ID: 0008
Revises: 0007
"""
from alembic import op
import sqlalchemy as sa


revision = '0008'
down_revision = '0007'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column('school', sa.Column('color', sa.String(length=7), nullable=True))


def downgrade() -> None:
    op.drop_column('school', 'color')
