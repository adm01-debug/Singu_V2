import { motion, useSpring, useMotionValue } from 'framer-motion';
import { useEffect, useState } from 'react';
import { cn } from '@/lib/utils';

interface MorphingNumberProps {
  value: number;
  className?: string;
  prefix?: string;
  suffix?: string;
  decimals?: number;
  duration?: number;
  formatAsCurrency?: boolean;
  formatAsPercentage?: boolean;
}

export function MorphingNumber({
  value,
  className,
  prefix = '',
  suffix = '',
  decimals = 0,
  duration = 0.8,
  formatAsCurrency = false,
  formatAsPercentage = false,
}: MorphingNumberProps) {
  const motionValue = useMotionValue(0);
  const springValue = useSpring(motionValue, {
    stiffness: 100,
    damping: 30,
    duration: duration * 1000,
  });
  
  const [displayValue, setDisplayValue] = useState('0');

  useEffect(() => {
    motionValue.set(value);
  }, [value, motionValue]);

  useEffect(() => {
    const unsubscribe = springValue.on('change', (latest) => {
      let formatted: string;
      
      if (formatAsCurrency) {
        formatted = new Intl.NumberFormat('pt-BR', {
          style: 'currency',
          currency: 'BRL',
          minimumFractionDigits: decimals,
          maximumFractionDigits: decimals,
        }).format(latest);
      } else if (formatAsPercentage) {
        formatted = `${latest.toFixed(decimals)}%`;
      } else {
        formatted = new Intl.NumberFormat('pt-BR', {
          minimumFractionDigits: decimals,
          maximumFractionDigits: decimals,
        }).format(latest);
      }
      
      setDisplayValue(formatted);
    });
    
    return () => unsubscribe();
  }, [springValue, decimals, formatAsCurrency, formatAsPercentage]);

  return (
    <motion.span
      className={cn('tabular-nums', className)}
      initial={{ opacity: 0, y: 10 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{ duration: 0.3 }}
    >
      {prefix}{displayValue}{suffix}
    </motion.span>
  );
}

export default MorphingNumber;
