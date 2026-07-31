import {
  IsString,
  IsEmail,
  IsInt,
  IsOptional,
  IsObject,
  IsBoolean,
  IsNumber,
  Min,
  ValidateNested,
} from 'class-validator'
import { Type } from 'class-transformer'
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger'
//src/users/dto/create-pro-user.dto.ts
// ── Nested billing address ────────────────────────────────────────────────────
export class BillingAddressDto {
  @IsOptional() @IsString() line1?: string | null
  @IsOptional() @IsString() line2?: string | null
  @IsOptional() @IsString() city?: string | null
  @IsOptional() @IsString() state?: string | null
  @IsOptional() @IsString() postalCode?: string | null
  @IsOptional() @IsString() country?: string | null
}

// ── Nested subscription data ──────────────────────────────────────────────────
export class SubscriptionDataDto {
  @IsOptional() @IsString() plan?: string
  @IsOptional() @IsString() type?: string
  @IsOptional() @IsString() status?: string
  @IsOptional() @IsInt() seats?: number
  @IsOptional() @IsInt() month?: number
  @IsOptional() @IsInt() year?: number

  // Billing cycle
  @IsOptional() @IsString() billingInterval?: string
  @IsOptional() @IsString() currentPeriodStart?: string | null
  @IsOptional() @IsString() currentPeriodEnd?: string | null
  @IsOptional() @IsBoolean() cancelAtPeriodEnd?: boolean
  @IsOptional() @IsString() trialEndsAt?: string | null

  // Payment
  @IsOptional() @IsNumber() amountPaid?: number | null
  @IsOptional() @IsNumber() pricePerSeat?: number | null
  @IsOptional() @IsNumber() priceTotal?: number | null
  @IsOptional() @IsString() currency?: string
  @IsOptional() @IsString() paymentDate?: string
  @IsOptional() @IsString() paymentStatus?: string

  // Stripe references
  @IsOptional() @IsString() stripeSubscriptionId?: string | null
  @IsOptional() @IsString() stripeSessionId?: string | null
  @IsOptional() @IsString() stripeCustomerId?: string | null
  @IsOptional() @IsString() stripeInvoiceId?: string | null
  @IsOptional() @IsString() stripePriceId?: string | null
  @IsOptional() @IsString() stripeProductId?: string | null
  @IsOptional() @IsString() stripePaymentIntentId?: string | null

  // Billing location
  @IsOptional() @IsString() billingEmail?: string | null
  @IsOptional() @IsString() billingCountry?: string | null

  @IsOptional()
  @IsObject()
  @ValidateNested()
  @Type(() => BillingAddressDto)
  billingAddress?: BillingAddressDto | null
}

// ── Main DTO ──────────────────────────────────────────────────────────────────
export class CreateProUserDto {
  // ── User fields ─────────────────────────────────────────
  @ApiProperty()
  @IsString()
  firstname: string

  @ApiProperty()
  @IsString()
  lastname: string

  @ApiProperty()
  @IsString()
  function: string

  @ApiProperty()
  @IsEmail()
  email: string

  @ApiProperty()
  @IsString()
  phone: string

  @ApiProperty()
  @IsString()
  password: string

  // ── Company fields ───────────────────────────────────────
  // ── Company fields ───────────────────────────────────────
  @ApiProperty()
  @IsString()
  companyName: string

  @ApiPropertyOptional({
    example: 'bureau_etude',
    description: 'Type d’organisme: bureau_etude, bureau_controle, entreprise_execution',
  })
  @IsOptional()
  @IsString()
  organismeType?: string | null

  @ApiProperty()
  @IsInt()
  @Min(1)
  seats: number

  // ── Stripe top-level ─────────────────────────────────────
  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  stripeCustomerId?: string | null

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  stripeSessionId?: string | null

  // ── Full subscription data ───────────────────────────────
  @ApiPropertyOptional()
  @IsOptional()
  @IsObject()
  @ValidateNested()
  @Type(() => SubscriptionDataDto)
  subscriptionData?: SubscriptionDataDto

  // ── Admin flag ───────────────────────────────────────────
  @ApiPropertyOptional({ default: true })
  @IsOptional()
  @IsBoolean()
  isAdmin?: boolean // ✅ optional override — defaults to true in service

}
