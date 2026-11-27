"""weekly days off and dated free days

Revision ID: 0009
Revises: 0008
"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


revision = '0009'
down_revision = '0008'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column('school', sa.Column('days_off', postgresql.JSONB(astext_type=sa.Text()), nullable=True))
    op.create_table('free_day',
    sa.Column('id', sa.Integer(), nullable=False),
    sa.Column('school_id', sa.Integer(), nullable=False),
    sa.Column('starts_on', sa.Date(), nullable=False),
    sa.Column('ends_on', sa.Date(), nullable=False),
    sa.Column('label', sa.String(length=80), nullable=False),
    sa.Column('created_at', sa.DateTime(timezone=True), nullable=False),
    sa.ForeignKeyConstraint(['school_id'], ['school.id'], ),
    sa.PrimaryKeyConstraint('id')
    )
    op.create_index(op.f('ix_free_day_school_id'), 'free_day', ['school_id'], unique=False)


def downgrade() -> None:
    op.drop_index(op.f('ix_free_day_school_id'), table_name='free_day')
    op.drop_table('free_day')
    op.drop_column('school', 'days_off')
