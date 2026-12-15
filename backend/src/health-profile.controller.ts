
import {
  Controller,
  Get,
  Patch,
  Body,
  Headers,
  UnauthorizedException,
} from '@nestjs/common';

import { JwtService } from '@nestjs/jwt';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';

import { PrismaService } from './prisma.service';
import { HealthProfileDto } from './health-profile.dto';

@ApiTags('health-profile')
@ApiBearerAuth()
@Controller('health-profile')
export class HealthProfileController {
  constructor(
    private db: PrismaService,
    private jwt: JwtService,
  ) {}

  private async owner(header?: string): Promise<string> {
    const token = header?.match(/^Bearer (\S+)$/i)?.[1];

    if (!token) {
      throw new UnauthorizedException();
    }

    try {
      const payload = await this.jwt.verifyAsync<{ sub: string }>(
        token,
        { algorithms: ['HS256'] },
      );

      if (typeof payload.sub !== 'string') {
        throw new Error();
      }

      const user = await this.db.user.findUnique({
        where: { id: payload.sub },
        select: { id: true },
      });

      if (!user) {
        throw new Error();
      }

      return payload.sub;
    } catch {
      throw new UnauthorizedException();
    }
  }

  @Get()
  async getProfile(
    @Headers('authorization') authorization: string,
  ) {
    const userId = await this.owner(authorization);

    const profile = await this.db.healthProfile.findUnique({
      where: { userId },
    });

    return {
      configured: profile !== null,
      profile,
    };
  }

  @Patch()
  async saveProfile(
    @Headers('authorization') authorization: string,
    @Body() dto: HealthProfileDto,
  ) {
    const userId = await this.owner(authorization);

    return this.db.healthProfile.upsert({
      where: { userId },
      update: {
        diabetesStatus: dto.diabetesStatus,
        healthGoal: dto.healthGoal,
        familyHistory: dto.familyHistory,
      },
      create: {
        userId,
        diabetesStatus: dto.diabetesStatus,
        healthGoal: dto.healthGoal,
        familyHistory: dto.familyHistory,
      },
    });
  }
}
