import { ApiProperty } from "@nestjs/swagger";

export class CreateEventActivityDto {
    @ApiProperty()
    eventId: number;
    
    @ApiProperty()
    activityId: number;

    @ApiProperty({ required: false })
    isPredefined?: boolean;

    @ApiProperty({ required: false, type: [Number] })
    taskControlIds?: number[];
  }
