import Model, { attr } from '@warp-drive/legacy/model';

export default class DeanModel extends Model {
  @attr numeral; // of the deanery, such as “IV”
  @attr deanName;
  @attr deanPhone;
}
