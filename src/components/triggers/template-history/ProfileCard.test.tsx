import { describe, it, expect, vi } from 'vitest';
import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { ProfileCard } from './ProfileCard';
import type { ProfileMetrics } from './types';

const metrics: ProfileMetrics = {
  profile: 'D',
  totalUsages: 3,
  successCount: 2,
  successRate: 66.6,
  avgRating: 4.2,
  topTemplates: [],
  trend: 'stable',
  recentUsages: [],
};

describe('ProfileCard', () => {
  it('cabeçalho é botão com aria-expanded e alterna pelo teclado', async () => {
    const onToggle = vi.fn();
    render(<ProfileCard metrics={metrics} isExpanded={false} onToggle={onToggle} />);

    const header = screen.getByRole('button', { expanded: false });
    header.focus();
    await userEvent.keyboard(' ');

    expect(onToggle).toHaveBeenCalledTimes(1);
    expect(header).toHaveAttribute('aria-expanded', 'false');
  });
});
