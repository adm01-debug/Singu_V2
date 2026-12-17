import { motion, AnimatePresence } from 'framer-motion';
import { cn } from '@/lib/utils';

// Badge with animated count
interface AnimatedBadgeProps {
  count: number;
  className?: string;
  maxCount?: number;
  variant?: 'default' | 'success' | 'warning' | 'destructive';
}

export function AnimatedBadge({ 
  count, 
  className, 
  maxCount = 99,
  variant = 'default',
}: AnimatedBadgeProps) {
  const displayCount = count > maxCount ? `${maxCount}+` : count.toString();
  
  const variantClasses = {
    default: 'bg-primary text-primary-foreground',
    success: 'bg-success text-success-foreground',
    warning: 'bg-warning text-warning-foreground',
    destructive: 'bg-destructive text-destructive-foreground',
  };

  return (
    <AnimatePresence>
      {count > 0 && (
        <motion.div
          initial={{ scale: 0, opacity: 0 }}
          animate={{ scale: 1, opacity: 1 }}
          exit={{ scale: 0, opacity: 0 }}
          transition={{ type: 'spring', stiffness: 500, damping: 25 }}
          className={cn(
            'min-w-[20px] h-5 px-1.5 rounded-full flex items-center justify-center',
            'text-xs font-semibold',
            variantClasses[variant],
            className
          )}
        >
          <motion.span
            key={displayCount}
            initial={{ y: -10, opacity: 0 }}
            animate={{ y: 0, opacity: 1 }}
            exit={{ y: 10, opacity: 0 }}
            transition={{ duration: 0.15 }}
          >
            {displayCount}
          </motion.span>
        </motion.div>
      )}
    </AnimatePresence>
  );
}
