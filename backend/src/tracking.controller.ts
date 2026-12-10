import { Controller, Get, Post, Patch, Delete, Body, Param, Headers, UnauthorizedException, NotFoundException } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { IsString, Length, IsNumber, Min, Max, IsISO8601, Matches } from 'class-validator';
import { PrismaService } from './prisma.service';
class ProfileDto { @IsString() @Length(2,100) name!: string; }
class GlucoseDto { @IsNumber() @Min(0) @Max(10000) value!: number; @IsISO8601() recordedAt!: string; @IsString() @Length(0,500) notes!: string; }
class ReminderDto { @IsString() @Length(1,100) name!: string; @Matches(/^([01]\d|2[0-3]):[0-5]\d$/) time!: string; }
@ApiTags('tracking') @ApiBearerAuth() @Controller('tracking')
export class TrackingController {
 constructor(private db: PrismaService, private jwt: JwtService) {}
 private async owner(header?: string): Promise<string> {
  const token=header?.match(/^Bearer (\S+)$/i)?.[1]; if(!token) throw new UnauthorizedException();
  try { const p=await this.jwt.verifyAsync<{sub:string}>(token,{algorithms:['HS256']}); if(typeof p.sub!=='string') throw new Error(); if(!await this.db.user.findUnique({where:{id:p.sub},select:{id:true}})) throw new Error(); return p.sub; } catch { throw new UnauthorizedException(); }
 }
 @Patch('profile') async profile(@Headers('authorization') h:string,@Body() d:ProfileDto) { return this.db.user.update({where:{id:await this.owner(h)},data:{name:d.name},select:{id:true,name:true,email:true,createdAt:true}}); }
 @Get('glucose') async glucose(@Headers('authorization') h:string) { return this.db.glucoseRecord.findMany({where:{userId:await this.owner(h)},orderBy:{recordedAt:'desc'},take:500}); }
 @Post('glucose') async addGlucose(@Headers('authorization') h:string,@Body() d:GlucoseDto) { return this.db.glucoseRecord.create({data:{...d,recordedAt:new Date(d.recordedAt),userId:await this.owner(h)}}); }
 @Patch('glucose/:id') async editGlucose(@Headers('authorization') h:string,@Param('id') id:string,@Body() d:GlucoseDto) { const r=await this.db.glucoseRecord.updateMany({where:{id,userId:await this.owner(h)},data:{...d,recordedAt:new Date(d.recordedAt)}}); if(!r.count) throw new NotFoundException(); return r; }
 @Delete('glucose/:id') async deleteGlucose(@Headers('authorization') h:string,@Param('id') id:string) { const r=await this.db.glucoseRecord.deleteMany({where:{id,userId:await this.owner(h)}}); if(!r.count) throw new NotFoundException(); return r; }
 @Get('reminders') async reminders(@Headers('authorization') h:string) { return this.db.medicationReminder.findMany({where:{userId:await this.owner(h)},orderBy:{time:'asc'}}); }
 @Post('reminders') async addReminder(@Headers('authorization') h:string,@Body() d:ReminderDto) { return this.db.medicationReminder.create({data:{...d,userId:await this.owner(h)}}); }
 @Patch('reminders/:id') async editReminder(@Headers('authorization') h:string,@Param('id') id:string,@Body() d:ReminderDto) { const r=await this.db.medicationReminder.updateMany({where:{id,userId:await this.owner(h)},data:d}); if(!r.count) throw new NotFoundException(); return r; }
 @Delete('reminders/:id') async deleteReminder(@Headers('authorization') h:string,@Param('id') id:string) { const r=await this.db.medicationReminder.deleteMany({where:{id,userId:await this.owner(h)}}); if(!r.count) throw new NotFoundException(); return r; }
}
