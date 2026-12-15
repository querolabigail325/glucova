
import {
  IsEnum,
  IsString,
  IsISO8601,
  IsOptional,
  Length,
  Matches,
} from 'class-validator';

import { MealType } from '@prisma/client';

export class MealDto {
  @IsEnum(MealType)
  mealType!: MealType;

  @IsString()
  @Length(1, 1000)
  @Matches(/\S/)
  foods!: string;

  @IsOptional()
  @IsString()
  @Length(0, 500)
  notes?: string;

  @IsISO8601({ strict: true })
  recordedAt!: string;
}
