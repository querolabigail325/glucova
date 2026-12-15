
import { IsBoolean, IsEnum, IsOptional } from 'class-validator';
import { DiabetesStatus, HealthGoal } from '@prisma/client';

export class HealthProfileDto {
  @IsEnum(DiabetesStatus)
  diabetesStatus!: DiabetesStatus;

  @IsEnum(HealthGoal)
  healthGoal!: HealthGoal;

  @IsOptional()
  @IsBoolean()
  familyHistory?: boolean | null;
}
