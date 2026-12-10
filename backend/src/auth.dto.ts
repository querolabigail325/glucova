import { IsEmail, IsString, Length, MaxLength } from 'class-validator';
import { ApiProperty } from '@nestjs/swagger';
export class LoginDto {
  @ApiProperty({example:'demo@example.com'}) @IsEmail() @MaxLength(254) email!: string;
  @ApiProperty({minLength:8, maxLength:72}) @IsString() @Length(8,72) password!: string;
}
export class RegisterDto extends LoginDto {
  @ApiProperty({example:'Usuario Demo'}) @IsString() @Length(2,100) name!: string;
}
