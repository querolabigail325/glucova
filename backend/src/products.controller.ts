import { Controller, Get, Param, Headers, UnauthorizedException, BadRequestException, NotFoundException, ServiceUnavailableException } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
@ApiTags('products') @ApiBearerAuth() @Controller('tracking/products')
export class ProductsController {
 constructor(private jwt: JwtService) {}
 @Get(':code') async lookup(@Headers('authorization') header:string,@Param('code') code:string) {
  try { await this.jwt.verifyAsync(header?.match(/^Bearer (\S+)$/i)?.[1] ?? '',{algorithms:['HS256']}); } catch { throw new UnauthorizedException(); }
  if(!/^\d{8,14}$/.test(code)) throw new BadRequestException();
  let data:any;
  try {
   const response=await fetch(`https://world.openfoodfacts.org/api/v2/product/${code}.json?fields=product_name,brands,ingredients_text`,{headers:{'User-Agent':'GLUCOVA educational demo/0.1'},signal:AbortSignal.timeout(8000)});
   if(response.status===404) throw new NotFoundException('Producto no encontrado');
   if(!response.ok) throw new Error();
   data=await response.json();
  } catch(e) { if(e instanceof NotFoundException) throw e; throw new ServiceUnavailableException('Open Food Facts no disponible'); }
  if(data.status!==1 || !data.product) throw new NotFoundException('Producto no encontrado');
  const p=data.product;
  return {name:p.product_name || 'Sin nombre',brand:p.brands || 'No disponible',ingredients:p.ingredients_text || 'No disponible'};
 }
}
