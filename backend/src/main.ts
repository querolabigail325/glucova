import 'reflect-metadata';
import { NestFactory } from '@nestjs/core';
import { ValidationPipe } from '@nestjs/common';
import { SwaggerModule, DocumentBuilder } from '@nestjs/swagger';
import { AppModule } from './app.module';
async function bootstrap(){
  const app=await NestFactory.create(AppModule);
  app.enableShutdownHooks();
  app.setGlobalPrefix('api');
  app.useGlobalPipes(new ValidationPipe({whitelist:true,forbidNonWhitelisted:true,transform:true}));
  const config=new DocumentBuilder().setTitle('GLUCOVA API').setVersion('0.1').addBearerAuth().build();
  SwaggerModule.setup('docs',app,SwaggerModule.createDocument(app,config));
  await app.listen(Number(process.env.PORT ?? 3000),'127.0.0.1');
}
void bootstrap();
