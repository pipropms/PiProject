import { Company } from './company.entity';

export class UserCompany {
  id: number;
  userId: number;
  companyId: number;
  role: string;
  status: string;
  joinedAt: Date;
  company?: Company;
  user?: any;
}
