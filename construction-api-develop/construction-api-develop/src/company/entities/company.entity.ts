import { UserCompany } from './usercompany.entity';

export class Company {
  id: number;
  name: string;
  subscriptionStatus?: string;
  stripeCustomerId?: string;
  stripeSubscriptionId?: string;
  stripeSessionId?: string;
  createdAt: Date;
  updatedAt: Date;
  userCompanies?: UserCompany[];
}
