// ==============================================
// NEURO TOOLTIP SYSTEM - Educational Tooltips for Neuromarketing
// ==============================================

import * as React from 'react';
import {
  Tooltip,
  TooltipContent,
  TooltipProvider,
  TooltipTrigger,
} from '@/components/ui/tooltip';
import { Badge } from '@/components/ui/badge';
import { HelpCircle, Zap, Heart, Lightbulb } from 'lucide-react';
import { BrainSystem, PrimalStimulus, Neurochemical } from '@/types/neuromarketing';
import { BRAIN_SYSTEM_INFO, PRIMAL_STIMULUS_INFO, NEUROCHEMICAL_INFO } from '@/data/neuromarketingData';
import { BRAIN_EDUCATION, STIMULUS_EDUCATION, CHEMICAL_EDUCATION } from '@/data/neuroEducation';
import { cn } from '@/lib/utils';

// ============================================
// TYPES
// ============================================
type NeuroConceptType = 'brain' | 'stimulus' | 'chemical' | 'custom';

interface NeuroTooltipProps {
  type: NeuroConceptType;
  concept?: BrainSystem | PrimalStimulus | Neurochemical;
  customTitle?: string;
  customDescription?: string;
  customTips?: string[];
  children: React.ReactNode;
  showIcon?: boolean;
  iconPosition?: 'left' | 'right';
  className?: string;
}

// ============================================
// EDUCATIONAL CONTENT
// ============================================
// ============================================
// COMPONENT
// ============================================
const NeuroTooltip = ({
  type,
  concept,
  customTitle,
  customDescription,
  customTips,
  children,
  showIcon = true,
  iconPosition = 'right',
  className
}: NeuroTooltipProps) => {
  // Get content based on type
  const getContent = () => {
    if (type === 'custom') {
      return {
        title: customTitle || 'Dica',
        icon: <Lightbulb className="h-4 w-4" />,
        color: 'hsl(var(--primary))',
        mainDescription: customDescription || '',
        tips: customTips || []
      };
    }

    if (type === 'brain' && concept) {
      const info = BRAIN_SYSTEM_INFO[concept as BrainSystem];
      const education = BRAIN_EDUCATION[concept as BrainSystem];
      return {
        title: info.namePt,
        icon: info.icon,
        color: info.color,
        mainDescription: education.science,
        tips: [education.salesTip]
      };
    }

    if (type === 'stimulus' && concept) {
      const info = PRIMAL_STIMULUS_INFO[concept as PrimalStimulus];
      const education = STIMULUS_EDUCATION[concept as PrimalStimulus];
      return {
        title: info.namePt,
        icon: <Zap className="h-4 w-4" />,
        color: info.color,
        mainDescription: education.science,
        tips: [`Exemplo: ${education.example}`]
      };
    }

    if (type === 'chemical' && concept) {
      const info = NEUROCHEMICAL_INFO[concept as Neurochemical];
      const education = CHEMICAL_EDUCATION[concept as Neurochemical];
      return {
        title: info.namePt,
        icon: <Heart className="h-4 w-4" />,
        color: info.color,
        mainDescription: education.function,
        tips: [`Como ativar: ${education.trigger}`]
      };
    }

    return null;
  };

  const content = getContent();
  if (!content) return <>{children}</>;

  const IconComponent = () => (
    <HelpCircle 
      className="h-3.5 w-3.5 text-muted-foreground hover:text-foreground transition-colors cursor-help" 
    />
  );

  return (
    <TooltipProvider>
      <Tooltip delayDuration={300}>
        <TooltipTrigger asChild>
          <span className={cn("inline-flex items-center gap-1 cursor-help", className)}>
            {showIcon && iconPosition === 'left' && <IconComponent />}
            {children}
            {showIcon && iconPosition === 'right' && <IconComponent />}
          </span>
        </TooltipTrigger>
        <TooltipContent 
          side="top" 
          className="max-w-xs p-0 overflow-hidden"
          sideOffset={8}
        >
          <div className="p-3 space-y-2">
            {/* Header */}
            <div className="flex items-center gap-2">
              <div 
                className="p-1.5 rounded-md text-primary-foreground text-sm"
                style={{ backgroundColor: content.color }}
              >
                {content.icon}
              </div>
              <span className="font-semibold text-sm">{content.title}</span>
              <Badge variant="outline" className="text-[10px] ml-auto">
                Neurociência
              </Badge>
            </div>

            {/* Description */}
            <p className="text-xs text-muted-foreground leading-relaxed">
              {content.mainDescription}
            </p>

            {/* Tips */}
            {content.tips.length > 0 && (
              <div className="pt-2 border-t">
                {content.tips.map((tip, index) => (
                  <div key={`${tip.slice(0, 20)}-${index}`} className="flex items-start gap-1.5">
                    <Lightbulb className="h-3 w-3 text-warning mt-0.5 flex-shrink-0" />
                    <p className="text-xs text-warning dark:text-warning">{tip}</p>
                  </div>
                ))}
              </div>
            )}
          </div>
        </TooltipContent>
      </Tooltip>
    </TooltipProvider>
  );
};

// ============================================
// CONVENIENCE COMPONENTS
// ============================================
export const BrainTooltip = ({ 
  brain, 
  children,
  ...props 
}: { brain: BrainSystem; children: React.ReactNode } & Partial<NeuroTooltipProps>) => (
  <NeuroTooltip type="brain" concept={brain} {...props}>
    {children}
  </NeuroTooltip>
);

export const StimulusTooltip = ({ 
  stimulus, 
  children,
  ...props 
}: { stimulus: PrimalStimulus; children: React.ReactNode } & Partial<NeuroTooltipProps>) => (
  <NeuroTooltip type="stimulus" concept={stimulus} {...props}>
    {children}
  </NeuroTooltip>
);

export const ChemicalTooltip = ({ 
  chemical, 
  children,
  ...props 
}: { chemical: Neurochemical; children: React.ReactNode } & Partial<NeuroTooltipProps>) => (
  <NeuroTooltip type="chemical" concept={chemical} {...props}>
    {children}
  </NeuroTooltip>
);

export const CustomNeuroTooltip = ({ 
  title, 
  description, 
  tips,
  children,
  ...props 
}: { 
  title: string; 
  description: string; 
  tips?: string[];
  children: React.ReactNode;
} & Partial<NeuroTooltipProps>) => (
  <NeuroTooltip 
    type="custom" 
    customTitle={title}
    customDescription={description}
    customTips={tips}
    {...props}
  >
    {children}
  </NeuroTooltip>
);

export default NeuroTooltip;
