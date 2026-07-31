import { Test, TestingModule } from '@nestjs/testing';
import { UsersController } from './users.controller';
import { UsersService } from './users.service';
import { CreateUserDto } from './dto/create-user.dto';

describe('UsersController', () => {
  let controller: UsersController;
  let service: UsersService;

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      controllers: [UsersController],
      providers: [
        {
          provide: UsersService,
          useValue: {
            createUser: jest.fn(),
          },
        },
      ],
    }).compile();

    controller = module.get<UsersController>(UsersController);
    service = module.get<UsersService>(UsersService);
  });

  it('should be defined', () => {
    expect(controller).toBeDefined();
  });

  describe('register', () => {
    it('should register a new user', async () => {
      const createUserDto: CreateUserDto = {
        firstname: 'John',
        lastname: 'Doe',
        function: 'Engineer',
        email: 'john.doe@example.com',
        phone: '123456789',
        password: 'password',
        imageId: null,
        resetToken: null
      };
      const user = { ...createUserDto, id: 1 };
      const token = 'fakeToken';
      const serviceResponse = { statusCode: 200, data: { user, token } };

      jest.spyOn(service, 'createUser').mockResolvedValue(serviceResponse as never);

      const result = await controller.register(createUserDto);

      expect(service.createUser).toHaveBeenCalledWith(createUserDto);
      expect(result).toEqual(serviceResponse);
    });
  });
});
