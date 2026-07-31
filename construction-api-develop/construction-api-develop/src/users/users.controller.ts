import {
  Body,
  Controller,
  HttpCode,
  HttpException,
  HttpStatus,
  Logger,
  Post,
  Get,
  Req,
  Res,
  Patch,
  Param,
  Put,
  Delete,
  UseGuards,
  BadRequestException,
  Query,
} from '@nestjs/common';
import { UsersService } from './users.service';
import { CreateUserDto } from './dto/create-user.dto';
import { UpdateUserDto } from './dto/update-user.dto';
import { LoginUserDto } from './dto/login-user.dto';
import { ForgotPasswordDto } from './dto/forgot-password.dto';
import { ResetPasswordDto } from './dto/reset-password.dto';
import { ValidateActivationDto } from './dto/validate-activation.dto';
import {
  ApiBearerAuth,
  ApiOperation,
  ApiResponse,
  ApiTags,
} from '@nestjs/swagger';
import { ValidateResetCodeDto } from './dto/validate-reset.dto';
import { SendVerificationCodeDto } from './dto/sendVerificationCode.dto';
import { UpdateUserImageDto } from './dto/update-image.dto';
import { ChangePasswordDto } from './dto/change-password.dto';
import { InviteUserDto } from './dto/invite-user.dto';
import { SocialProvider } from './dto/social-auth.dto';
import { GoogleAuthDto } from './dto/google-auth.dto';
import { MicrosoftAuthDto } from './dto/microsoft-auth.dto';
import { AppleAuthDto } from './dto/apple-auth.dto';
import { UpdateDeviceTokenDto } from './dto/update-device-token.dto';
import { ResendActivationDto } from './dto/resend-activation.dto';
import { InviteCompanyUserDto } from './dto/invite-company-user.dto';
import { SetPasswordFromInviteDto } from './dto/set-password-from-invite.dto';
import { CreateProUserDto } from './dto/create-pro-user.dto';
import { AuthGuard } from '@nestjs/passport';
import { sanitizeLogValue } from '../prisma/prisma.service';

const SIGNUP_FAILURE_MESSAGE =
  "Impossible de finaliser l'inscription. Veuillez réessayer plus tard.";

const DATABASE_CONNECTION_ERROR_PATTERN =
  /P1001|ENOTFOUND|ECONNREFUSED|ECONNRESET|ETIMEDOUT|getaddrinfo|Can't reach database|Can't reach the database|database server/i;

const PRISMA_ERROR_PATTERN =
  /Prisma|P\d{4}|Unique constraint|Foreign key constraint|Invalid .* invocation|Transaction API error/i;

function getExceptionMessage(error: unknown) {
  return error instanceof Error ? error.message : String(error);
}

function isDatabaseConnectionError(error: unknown) {
  return DATABASE_CONNECTION_ERROR_PATTERN.test(getExceptionMessage(error));
}

function isPrismaError(error: unknown) {
  return PRISMA_ERROR_PATTERN.test(getExceptionMessage(error));
}

function hasCreatedSignupEntities(result: any) {
  return Boolean(result?.data?.user?.id && result?.data?.company?.id);
}

@ApiTags('Users')
@Controller('users')
export class UsersController {
  private readonly logger = new Logger(UsersController.name);

  constructor(private readonly usersService: UsersService) {}

  @Post('register')
  @ApiOperation({ summary: 'Register a new user' })
  @ApiResponse({
    status: 200,
    description: 'User registered successfully',
    schema: {
      example: {
        statusCode: 200,
        data: {
          user: {
            id: 1,
            firstname: 'John',
            lastname: 'Doe',
            function: 'Developer',
            email: 'john@example.com',
            phone: '+123456789',
            imageId: 1,
            organizationId: 2,
          },
          token: 'jwt_token_here',
        },
      },
    },
  })
  @ApiResponse({
    status: 400,
    description: 'Bad Request',
  })
  @ApiResponse({
    status: 401,
    description: 'Unauthorized / Email already exists',
  })
  async register(@Body() createUserDto: CreateUserDto) {
    try {
      const result = await this.usersService.createUser(createUserDto);
      return result;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.UNAUTHORIZED);
    }
  }

  @Post('login')
  async login(@Body() loginUserDto: LoginUserDto) {
    const email = loginUserDto?.email?.trim();
    this.logger.log(
      `[AUTH DEBUG] POST /users/login body=${JSON.stringify({
        email,
        hasPassword: Boolean(loginUserDto?.password),
        passwordLength: loginUserDto?.password?.length ?? 0,
      })}`,
    );

    try {
      const result = await this.usersService.login(loginUserDto);
      return result;
    } catch (error) {
      const response =
        error instanceof HttpException ? error.getResponse() : error.message;
      const message = this.getErrorMessage(response);
      this.logger.warn(
        `[AUTH DEBUG] POST /users/login failed email=${email ?? 'missing'} reason=${message}`,
      );
      throw new HttpException(response, HttpStatus.BAD_REQUEST);
    }
  }

  private getErrorMessage(response: unknown): string {
    if (typeof response === 'string') return response;
    if (Array.isArray(response)) return response.join('; ');
    if (response && typeof response === 'object' && 'message' in response) {
      const message = (response as { message?: unknown }).message;
      if (Array.isArray(message)) return message.join('; ');
      if (message !== undefined && message !== null) return String(message);
    }
    return 'Login failed';
  }

  @Post('forgot-password')
  async forgotPassword(@Body() forgotPasswordDto: ForgotPasswordDto) {
    try {
      const result = await this.usersService.sendResetPasswordEmail(
        forgotPasswordDto.email,
      );
      return result;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.UNAUTHORIZED);
    }
  }

  @Post('reset-password')
  async resetPassword(@Body() resetPasswordDto: ResetPasswordDto) {
    try {
      const result = await this.usersService.resetPassword(
        resetPasswordDto.email,
        resetPasswordDto.resetCode,
        resetPasswordDto.newPassword,
      );
      return result;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.UNAUTHORIZED);
    }
  }

  @Get('get-me')
  @ApiBearerAuth('access-token')
  async getme(@Req() req) {
    try {
      const user = await this.usersService.findOneById(req['userId']);
      return user;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.UNAUTHORIZED);
    }
  }

  @Post('change-password')
  @ApiBearerAuth('access-token')
  async changePassword(@Body() changePasswordDto: ChangePasswordDto) {
    try {
      const response =
        await this.usersService.changePassword(changePasswordDto);
      return response; // Retourne le message de succès
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST); // Gérer les erreurs
    }
  }

  @Post('invite')
  async inviteUser(@Body() inviteUserDto: InviteUserDto) {
    try {
      const result = await this.usersService.inviteUser(inviteUserDto);
      return result;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  @Post('invite-company-user')
  @ApiBearerAuth('access-token')
  @UseGuards(AuthGuard('jwt'))
  @ApiOperation({ summary: 'Invite a user to a company' })
  @ApiResponse({ status: 200, description: 'Invitation sent successfully' })
  async inviteCompanyUser(@Body() data: InviteCompanyUserDto, @Req() req) {
    try {
      const inviterId = Number(req.user?.userId);

      if (!inviterId || Number.isNaN(inviterId)) {
        throw new BadRequestException('Invalid authenticated user');
      }

      return await this.usersService.inviteCompanyUser(data, inviterId);
    } catch (error) {
      throw new HttpException(
        error.message || 'Failed to send invitation',
        HttpStatus.BAD_REQUEST,
      );
    }
  }

  @Post('set-password-from-invite')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Create password from invitation token' })
  @ApiResponse({ status: 200, description: 'Password created successfully' })
  async setPasswordFromInvite(@Body() dto: SetPasswordFromInviteDto) {
    return this.usersService.setPasswordFromInvite(dto);
  }

  @Post('accept-company-invite')
  async acceptCompanyInvite(@Body() data: SetPasswordFromInviteDto) {
    try {
      const result = await this.usersService.acceptCompanyInvite(data);
      return result;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  @Get()
  @ApiBearerAuth('access-token')
  @UseGuards(AuthGuard('jwt'))
  async findAll(@Req() req, @Res() res) {
    const userId = Number(req.user?.userId ?? req.user?.id ?? req['userId']);

    console.log('REQ USER =', req.user);
    console.log('RESOLVED USER ID =', userId);

    const users = await this.usersService.findAll(userId);

    return res.status(HttpStatus.OK).json({
      statusCode: HttpStatus.OK,
      data: users,
    });
  }

  @Post('send-activation-code')
  async sendActivationCode(@Body() data: SendVerificationCodeDto) {
    try {
      const result = await this.usersService.sendActivationCode(data);
      return result;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  @Post('resend-activation-code')
  @ApiOperation({ summary: 'Resend activation code to an existing user' })
  @ApiResponse({
    status: 200,
    description: 'Activation code resent successfully',
    schema: {
      example: {
        statusCode: 200,
        message: 'Activation code resent successfully',
      },
    },
  })
  @ApiResponse({ status: 400, description: 'Bad Request' })
  async resendActivationCode(@Body() data: ResendActivationDto) {
    try {
      const result = await this.usersService.resendActivationCode(data.email);
      return result;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }
  @Post('validate-reset-code')
  async validateRestCode(@Body() data: ValidateResetCodeDto) {
    try {
      const user = await this.usersService.validateResetCode(data);
      return user;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }
  @Post('update-image')
  async updateUserImage(@Body() data: UpdateUserImageDto) {
    try {
      const updatedUser = await this.usersService.updateUserImage(data);
      return updatedUser;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }
  @Post('validate-activation-code')
  async validateActivationCode(@Body() data: ValidateActivationDto) {
    try {
      const user = await this.usersService.validateActivationCode(data);
      return user;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }
  @Patch('update-user')
  @ApiBearerAuth('access-token')
  async updateUser(@Body() data: UpdateUserDto, @Req() req) {
    try {
      const user = await this.usersService.updateUser(req['userId'], data);
      return user;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.UNAUTHORIZED);
    }
  }
  @Post('deactivate/:id')
  @ApiBearerAuth('access-token')
  async desactivateUser(@Param('id') id: string) {
    try {
      const userId = parseInt(id, 10);
      const response = await this.usersService.deactivateUser(userId);
      return response;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.UNAUTHORIZED);
    }
  }
  @Post('reactivate/:id')
  @ApiBearerAuth('access-token')
  async reactivateUser(@Param('id') id: string) {
    try {
      const userId = parseInt(id, 10);
      const response = await this.usersService.reactivateUser(userId);
      return response;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.UNAUTHORIZED);
    }
  }

  @Post('reactivate-admin-user/:id')
  @ApiBearerAuth('access-token')
  async reactivateAdminUser(@Param('id') id: string) {
    try {
      const userId = parseInt(id, 10);
      const response = await this.usersService.reactivateAdminUser(userId);
      return response;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.UNAUTHORIZED);
    }
  }

  @Post('deactivate-admin-user/:id')
  @ApiBearerAuth('access-token')
  async deactivateAdminUser(@Param('id') id: string) {
    try {
      const userId = parseInt(id, 10);
      const response = await this.usersService.deactivateAdminUser(userId);
      return response;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.UNAUTHORIZED);
    }
  }

  @Post('make-admin/:id')
  @ApiBearerAuth('access-token')
  @ApiOperation({ summary: 'Grant admin privileges to a user' })
  @ApiResponse({
    status: 200,
    description: 'Admin privileges granted successfully',
    schema: {
      example: {
        statusCode: 200,
        message: 'Droits administrateur accordés avec succès',
        data: {
          id: 1,
          email: 'user@example.com',
          firstname: 'John',
          lastname: 'Doe',
          isAdmin: true,
        },
      },
    },
  })

  // demotepromote admin user
  @ApiResponse({
    status: 400,
    description: 'Bad Request - User not found or already admin',
  })
  @ApiResponse({ status: 401, description: 'Unauthorized' })
  async makeAdmin(@Param('id') id: string) {
    try {
      const userId = parseInt(id, 10);
      const response = await this.usersService.makeAdmin(userId);
      return response;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  @Post('demote-admin/:id')
  @ApiResponse({
    status: 200,
    description: 'Admin rights removed successfully',
  })
  @ApiResponse({
    status: 400,
    description: 'Bad Request - User not found or not admin',
  })
  @ApiResponse({ status: 401, description: 'Unauthorized' })
  async demoteAdmin(@Param('id') id: string) {
    try {
      const userId = parseInt(id, 10);
      const response = await this.usersService.demoteAdmin(userId);
      return response;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  @Delete(':id')
  @ApiBearerAuth('access-token')
  @ApiOperation({ summary: 'Delete a user permanently' })
  @ApiResponse({
    status: 200,
    description: 'User has been permanently deleted',
    schema: {
      example: {
        statusCode: 200,
        message: 'User has been permanently deleted',
      },
    },
  })
  @ApiResponse({ status: 400, description: 'Bad Request' })
  @ApiResponse({ status: 401, description: 'Unauthorized' })
  async deleteUser(@Param('id') id: string) {
    try {
      const userId = parseInt(id, 10);
      const response = await this.usersService.deleteUser(userId);
      return response;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  @Get('company-users')
  @ApiBearerAuth('access-token')
  @UseGuards(AuthGuard('jwt'))
  async getCompanyUsers(
    @Req() req,
    @Query('projectId') projectIdParam?: string,
    @Query('companyId') companyIdParam?: string,
    @Query('organizationId') organizationIdParam?: string,
  ) {
    const userId = Number(req.user?.userId ?? req.user?.id ?? req['userId']);
    const projectId = this.parseOptionalInt(projectIdParam);
    const companyId = this.parseOptionalInt(companyIdParam);
    const organizationId = this.parseOptionalInt(organizationIdParam);

    console.log('REQ USER =', req.user);
    console.log('RESOLVED USER ID =', userId);
    console.log('[USERS][company-users] request params =', {
      userId,
      projectId,
      companyId,
      organizationId,
    });

    if (!userId || Number.isNaN(userId)) {
      throw new BadRequestException('Invalid authenticated user');
    }

    const users = await this.usersService.findAll(
      userId,
      { projectId, companyId, organizationId },
      { includeRequester: true },
    );
    console.log('[USERS][company-users] response users count =', users.length);

    return {
      data: users,
    };
  }

  private parseOptionalInt(value?: string) {
    if (value === undefined || value === null || value.trim() === '') {
      return undefined;
    }

    const parsed = Number(value);
    return Number.isFinite(parsed) ? parsed : undefined;
  }

  @Get(':id')
  @ApiBearerAuth('access-token')
  @ApiOperation({ summary: 'Get user by ID' })
  @ApiResponse({
    status: 200,
    description: 'Returns the user with the specified ID',
    schema: {
      example: {
        statusCode: 200,
        user: {
          id: 1,
          email: 'user@example.com',
          firstname: 'John',
          lastname: 'Doe',
          isActive: true,
          isConfirmed: true,
        },
      },
    },
  })
  @ApiResponse({ status: 400, description: 'Bad Request' })
  @ApiResponse({ status: 401, description: 'Unauthorized' })
  async getUserById(@Param('id') id: string) {
    try {
      const userId = parseInt(id, 10);
      const result = await this.usersService.findOneById(userId);
      return result;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  @Patch('update-device-token')
  @ApiBearerAuth('access-token')
  @ApiOperation({ summary: 'Update device token for push notifications' })
  @ApiResponse({
    status: 200,
    description: 'Device token updated successfully',
    schema: {
      example: {
        statusCode: 200,
        message: 'Device token updated successfully',
        data: {
          id: 1,
          email: 'user@example.com',
          deviceToken: 'device_token_here',
        },
      },
    },
  })
  @ApiResponse({ status: 400, description: 'Bad Request' })
  @ApiResponse({ status: 401, description: 'Unauthorized' })
  async updateDeviceToken(
    @Body() updateDeviceTokenDto: UpdateDeviceTokenDto,
    @Req() req,
  ) {
    try {
      const result = await this.usersService.updateDeviceToken(
        updateDeviceTokenDto.idUser,
        updateDeviceTokenDto.deviceToken,
      );
      return result;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  // Google Authentication
  @Post('google/login')
  @ApiOperation({ summary: 'Login with Google' })
  @ApiResponse({
    status: 200,
    description: 'Successfully logged in with Google',
    schema: {
      example: {
        user: {
          id: 1,
          email: 'user@example.com',
          firstname: 'John',
          lastname: 'Doe',
          isActive: true,
          isConfirmed: true,
        },
        token: 'jwt_token_here',
      },
    },
  })
  @ApiResponse({ status: 400, description: 'Bad Request' })
  async googleLogin(@Body() body: GoogleAuthDto) {
    try {
      const token = body.firebaseToken ?? body.token;
      if (!token) {
        throw new Error('Google token is required');
      }
      const result = await this.usersService.socialAuth(
        {
          token,
          provider: SocialProvider.GOOGLE,
        },
        true,
      );
      return result;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  @Post('google/register')
  @ApiOperation({ summary: 'Register with Google' })
  @ApiResponse({
    status: 200,
    description: 'Successfully registered with Google',
    schema: {
      example: {
        user: {
          id: 1,
          email: 'user@example.com',
          firstname: 'John',
          lastname: 'Doe',
          isActive: true,
          isConfirmed: true,
        },
        token: 'jwt_token_here',
      },
    },
  })
  @ApiResponse({ status: 400, description: 'Bad Request' })
  async googleRegister(@Body() body: GoogleAuthDto) {
    try {
      const token = body.firebaseToken ?? body.token;
      if (!token) {
        throw new Error('Google token is required');
      }
      const result = await this.usersService.socialAuth(
        {
          token,
          provider: SocialProvider.GOOGLE,
        },
        false,
      );
      return result;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  // Microsoft Authentication
  @Post('microsoft/login')
  @ApiOperation({ summary: 'Login with Microsoft' })
  @ApiResponse({
    status: 200,
    description: 'Successfully logged in with Microsoft',
    schema: {
      example: {
        user: {
          id: 1,
          email: 'user@example.com',
          firstname: 'John',
          lastname: 'Doe',
          isActive: true,
          isConfirmed: true,
        },
        token: 'jwt_token_here',
      },
    },
  })
  @ApiResponse({ status: 400, description: 'Bad Request' })
  async microsoftLogin(@Body() body: MicrosoftAuthDto) {
    try {
      const result = await this.usersService.socialAuth(
        {
          token: body.token,
          provider: SocialProvider.MICROSOFT,
        },
        true,
      );
      return result;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  @Post('microsoft/register')
  @ApiOperation({ summary: 'Register with Microsoft' })
  @ApiResponse({
    status: 200,
    description: 'Successfully registered with Microsoft',
    schema: {
      example: {
        user: {
          id: 1,
          email: 'user@example.com',
          firstname: 'John',
          lastname: 'Doe',
          isActive: true,
          isConfirmed: true,
        },
        token: 'jwt_token_here',
      },
    },
  })
  @ApiResponse({ status: 400, description: 'Bad Request' })
  async microsoftRegister(@Body() body: MicrosoftAuthDto) {
    try {
      const result = await this.usersService.socialAuth(
        {
          token: body.token,
          provider: SocialProvider.MICROSOFT,
        },
        false,
      );
      return result;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  // Apple Authentication
  @Post('apple/login')
  @ApiOperation({ summary: 'Login with Apple' })
  @ApiResponse({
    status: 200,
    description: 'Successfully logged in with Apple',
    schema: {
      example: {
        user: {
          id: 1,
          email: 'user@example.com',
          firstname: 'John',
          lastname: 'Doe',
          isActive: true,
          isConfirmed: true,
        },
        token: 'jwt_token_here',
      },
    },
  })
  @ApiResponse({ status: 400, description: 'Bad Request' })
  async appleLogin(@Body() body: AppleAuthDto) {
    try {
      const result = await this.usersService.socialAuth(
        {
          token: body.token,
          provider: SocialProvider.APPLE,
        },
        true,
      );
      return result;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  @Post('apple/register')
  @ApiOperation({ summary: 'Register with Apple' })
  @ApiResponse({
    status: 200,
    description: 'Successfully registered with Apple',
    schema: {
      example: {
        user: {
          id: 1,
          email: 'user@example.com',
          firstname: 'John',
          lastname: 'Doe',
          isActive: true,
          isConfirmed: true,
        },
        token: 'jwt_token_here',
      },
    },
  })
  @ApiResponse({ status: 400, description: 'Bad Request' })
  async appleRegister(@Body() body: AppleAuthDto) {
    try {
      const result = await this.usersService.socialAuth(
        {
          token: body.token,
          provider: SocialProvider.APPLE,
        },
        false,
      );
      return result;
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  @Post('register-pro')
  @ApiOperation({ summary: 'Register a paid pro user with company' })
  async registerPro(@Body() createProUserDto: CreateProUserDto) {
    try {
      const result = await this.usersService.createProUser(createProUserDto);

      if (!hasCreatedSignupEntities(result)) {
        this.logger.error(
          `[register-pro] Incomplete signup response: ${sanitizeLogValue(result)}`,
        );
        throw new HttpException(
          SIGNUP_FAILURE_MESSAGE,
          HttpStatus.INTERNAL_SERVER_ERROR,
        );
      }

      return result;
    } catch (error) {
      if (error instanceof HttpException) {
        throw error;
      }

      if (isDatabaseConnectionError(error)) {
        this.logger.error(
          `[register-pro] Database unavailable: ${sanitizeLogValue(error)}`,
        );
        throw new HttpException(
          SIGNUP_FAILURE_MESSAGE,
          HttpStatus.SERVICE_UNAVAILABLE,
        );
      }

      if (isPrismaError(error)) {
        this.logger.error(
          `[register-pro] Prisma error: ${sanitizeLogValue(error)}`,
        );
        throw new HttpException(SIGNUP_FAILURE_MESSAGE, HttpStatus.BAD_REQUEST);
      }

      const message = getExceptionMessage(error);
      const status =
        message === 'Email already exists' ||
        message === 'This Stripe session has already been processed'
          ? HttpStatus.CONFLICT
          : HttpStatus.BAD_REQUEST;

      throw new HttpException(
        message || 'Failed to register pro user',
        status,
      );
    }
  }

  @Post('register-free')
  @ApiOperation({ summary: 'Register a free user with company' })
  async registerFree(@Body() createProUserDto: CreateProUserDto) {
    try {
      const result = await this.usersService.createProUser({
        ...createProUserDto,
        seats: 1,
        subscriptionData: {
          ...createProUserDto.subscriptionData,
          plan: 'free',
          type: 'free',
          status: 'active',
          paymentStatus: 'free',
          amountPaid: 0,
          pricePerSeat: 0,
          priceTotal: 0,
          currency: 'TND',
        },
      });

      if (!hasCreatedSignupEntities(result)) {
        this.logger.error(
          `[register-free] Incomplete signup response: ${sanitizeLogValue(result)}`,
        );
        throw new HttpException(
          SIGNUP_FAILURE_MESSAGE,
          HttpStatus.INTERNAL_SERVER_ERROR,
        );
      }

      return result;
    } catch (error) {
      if (error instanceof HttpException) {
        throw error;
      }

      if (isDatabaseConnectionError(error)) {
        this.logger.error(
          `[register-free] Database unavailable: ${sanitizeLogValue(error)}`,
        );
        throw new HttpException(
          SIGNUP_FAILURE_MESSAGE,
          HttpStatus.SERVICE_UNAVAILABLE,
        );
      }

      if (isPrismaError(error)) {
        this.logger.error(
          `[register-free] Prisma error: ${sanitizeLogValue(error)}`,
        );
        throw new HttpException(SIGNUP_FAILURE_MESSAGE, HttpStatus.BAD_REQUEST);
      }

      const message = getExceptionMessage(error);
      const status =
        message === 'Email already exists'
          ? HttpStatus.CONFLICT
          : HttpStatus.BAD_REQUEST;

      throw new HttpException(
        message || 'Failed to register free user',
        status,
      );
    }
  }
}
