import { Injectable, ConflictException, UnauthorizedException, BadRequestException } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { Prisma } from '@prisma/client';
import { hash, compare } from 'bcryptjs';
import { PrismaService } from './prisma.service';
import { LoginDto, RegisterDto } from './auth.dto';
const publicUser = {id:true,name:true,email:true,createdAt:true} as const;
@Injectable()
export class AuthService {
  constructor(private db: PrismaService, private jwt: JwtService) {}
  async register(dto: RegisterDto) {
    const name = dto.name.trim();
    if(name.length < 2 || Buffer.byteLength(dto.password,'utf8') > 72) throw new BadRequestException('Datos inválidos');
    try {
      const user = await this.db.user.create({data:{name,email:dto.email.trim().toLowerCase(),passwordHash:await hash(dto.password,12)},select:publicUser});
      return {user,accessToken:await this.jwt.signAsync({sub:user.id})};
    } catch(e) {
      if(e instanceof Prisma.PrismaClientKnownRequestError && e.code==='P2002') throw new ConflictException('Correo ya registrado');
      throw e;
    }
  }
  async login(dto: LoginDto) {
    if(Buffer.byteLength(dto.password,'utf8') > 72) throw new UnauthorizedException('Credenciales inválidas');
    const user = await this.db.user.findUnique({where:{email:dto.email.trim().toLowerCase()}});
    if(!user || !(await compare(dto.password,user.passwordHash))) throw new UnauthorizedException('Credenciales inválidas');
    return {user:{id:user.id,name:user.name,email:user.email,createdAt:user.createdAt},accessToken:await this.jwt.signAsync({sub:user.id})};
  }
  async profile(id:string) {
    const user=await this.db.user.findUnique({where:{id},select:publicUser});
    if(!user) throw new UnauthorizedException();
    return user;
  }
}
