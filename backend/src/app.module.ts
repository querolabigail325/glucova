
import {
  Module,
  Controller,
  Get,
} from '@nestjs/common';

import {
  ConfigModule,
  ConfigService,
} from '@nestjs/config';

import { JwtModule } from '@nestjs/jwt';

import {
  ThrottlerModule,
  ThrottlerGuard,
} from '@nestjs/throttler';

import { APP_GUARD } from '@nestjs/core';

import { PrismaService } from './prisma.service';
import { AuthService } from './auth.service';
import { AuthController } from './auth.controller';
import { TrackingController } from './tracking.controller';
import { ProductsController } from './products.controller';
import { HealthProfileController } from './health-profile.controller';
import { NutritionController } from './nutrition.controller';

@Controller('health')
class HealthController {
  @Get()
  health() {
    return {
      status: 'ok',
    };
  }
}

@Module({
  imports: [
    ConfigModule.forRoot({
      isGlobal: true,
    }),

    ThrottlerModule.forRoot([
      {
        ttl: 60000,
        limit: 30,
      },
    ]),

    JwtModule.registerAsync({
      inject: [ConfigService],

      useFactory: (config: ConfigService) => {
        const secret =
          config.getOrThrow<string>('JWT_SECRET');

        if (
          secret.length < 32 ||
          secret.startsWith('replace_')
        ) {
          throw new Error('Configure JWT_SECRET');
        }

        return {
          secret,

          signOptions: {
            expiresIn: '15m',
            algorithm: 'HS256',
          },
        };
      },
    }),
  ],

  controllers: [
    HealthController,
    AuthController,
    TrackingController,
    ProductsController,
    HealthProfileController,
    NutritionController,
  ],

  providers: [
    PrismaService,
    AuthService,
    {
      provide: APP_GUARD,
      useClass: ThrottlerGuard,
    },
  ],
})
export class AppModule {}
