import { Controller, Post, Get, Body, Headers, UnauthorizedException, HttpCode } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { JwtService } from '@nestjs/jwt';
import { AuthService } from './auth.service';
import { LoginDto, RegisterDto } from './auth.dto';
@ApiTags('auth')
@Controller('auth')
export class AuthController {
  constructor(private auth:AuthService, private jwt:JwtService) {}
  @Post('register') register(@Body() dto:RegisterDto) { return this.auth.register(dto); }
  @Post('login') @HttpCode(200) login(@Body() dto:LoginDto) { return this.auth.login(dto); }
  @Get('me') @ApiBearerAuth() async me(@Headers('authorization') authorization?:string) {
    const match=authorization?.match(/^Bearer (\S+)$/i);
    if(!match) throw new UnauthorizedException();
    let sub:string;
    try { const payload=await this.jwt.verifyAsync<{sub:string}>(match[1],{algorithms:['HS256']}); sub=payload.sub; if(typeof sub!=='string') throw new Error(); }
    catch { throw new UnauthorizedException(); }
    return this.auth.profile(sub);
  }
}
