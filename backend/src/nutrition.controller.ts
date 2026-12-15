
import {
  Controller,
  Get,
  Post,
  Patch,
  Delete,
  Body,
  Param,
  Headers,
  UnauthorizedException,
  NotFoundException,
  BadRequestException,
} from '@nestjs/common';

import { JwtService } from '@nestjs/jwt';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';

import { PrismaService } from './prisma.service';
import { MealDto } from './nutrition.dto';

@ApiTags('nutrition')
@ApiBearerAuth()
@Controller('nutrition')
export class NutritionController {
  constructor(
    private db: PrismaService,
    private jwt: JwtService,
  ) {}

  // Verificar la identidad del usuario.
  private async owner(header?: string): Promise<string> {
    const token = header?.match(/^Bearer (\S+)$/i)?.[1];

    if (!token) {
      throw new UnauthorizedException();
    }

    try {
      const payload = await this.jwt.verifyAsync<{
        sub: string;
      }>(token, {
        algorithms: ['HS256'],
      });

      if (typeof payload.sub !== 'string') {
        throw new Error();
      }

      const user = await this.db.user.findUnique({
        where: {
          id: payload.sub,
        },
        select: {
          id: true,
        },
      });

      if (!user) {
        throw new Error();
      }

      return payload.sub;
    } catch {
      throw new UnauthorizedException();
    }
  }

  // Validar fecha del registro.
  private validateDate(value: string): Date {
    const date = new Date(value);

    if (Number.isNaN(date.getTime())) {
      throw new BadRequestException(
        'Fecha inválida',
      );
    }

    if (date.getTime() > Date.now()) {
      throw new BadRequestException(
        'La fecha no puede ser futura',
      );
    }

    return date;
  }

  // Consultar historial de alimentación.
  @Get('meals')
  async getMeals(
    @Headers('authorization') h: string,
  ) {
    const userId = await this.owner(h);

    return this.db.mealRecord.findMany({
      where: {
        userId,
      },
      orderBy: {
        recordedAt: 'desc',
      },
      take: 500,
    });
  }

  // Registrar una comida.
  @Post('meals')
  async addMeal(
    @Headers('authorization') h: string,
    @Body() dto: MealDto,
  ) {
    const userId = await this.owner(h);

    return this.db.mealRecord.create({
      data: {
        userId,
        mealType: dto.mealType,
        foods: dto.foods.trim(),
        notes: dto.notes?.trim() ?? '',
        recordedAt: this.validateDate(
          dto.recordedAt,
        ),
      },
    });
  }

  // Editar un registro.
  @Patch('meals/:id')
  async editMeal(
    @Headers('authorization') h: string,
    @Param('id') id: string,
    @Body() dto: MealDto,
  ) {
    const userId = await this.owner(h);

    const result = await this.db.mealRecord.updateMany({
      where: {
        id,
        userId,
      },
      data: {
        mealType: dto.mealType,
        foods: dto.foods.trim(),
        notes: dto.notes?.trim() ?? '',
        recordedAt: this.validateDate(
          dto.recordedAt,
        ),
      },
    });

    if (!result.count) {
      throw new NotFoundException(
        'Registro no encontrado',
      );
    }

    return {
      id,
      updated: true,
    };
  }

  // Eliminar un registro.
  @Delete('meals/:id')
  async deleteMeal(
    @Headers('authorization') h: string,
    @Param('id') id: string,
  ) {
    const userId = await this.owner(h);

    const result = await this.db.mealRecord.deleteMany({
      where: {
        id,
        userId,
      },
    });

    if (!result.count) {
      throw new NotFoundException(
        'Registro no encontrado',
      );
    }

    return {
      id,
      deleted: true,
    };
  }
}
