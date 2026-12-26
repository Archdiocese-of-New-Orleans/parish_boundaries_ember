import Model, { attr } from '@warp-drive/legacy/model';

export default class LocationModel extends Model {
  @attr type;
  @attr name;
  @attr address;
  @attr address_2;
  @attr city;
  @attr state;
  @attr('number') zip;
  @attr lat;
  @attr lng;
  @attr('boolean') flag; //when type is school and flag is true then is a high school
  @attr color;
  @attr website;
  @attr phone; // parishes only, as (504) 555-0100
  @attr streetView; // where the camera is and how to aim it, if there’s a good photo
  @attr('date') createdAt;
  @attr('date') updatedAt;
}
